import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/online_round_unavailable.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/domain/usecases/submit_hint.dart';
import 'package:guess_party/features/game/presentation/cubit/game_ending.dart';
import 'package:guess_party/features/game/presentation/cubit/game_loader.dart';
import 'package:guess_party/features/game/presentation/cubit/game_retry_scheduler.dart';
import 'package:guess_party/features/game/presentation/cubit/game_snapshot_merger.dart';
import 'package:guess_party/features/game/presentation/cubit/game_state.dart';
import 'package:guess_party/features/game/presentation/cubit/game_subscriptions.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';
import 'package:guess_party/features/game/presentation/cubit/game_voting.dart';
import 'package:guess_party/features/game/presentation/cubit/round_follower.dart';
import 'package:guess_party/features/game/presentation/cubit/round_progress.dart';
import 'package:guess_party/features/game/presentation/coordinators/online_game_coordinator.dart';

export 'game_state.dart';

class GameCubit extends Cubit<GameState> implements OnlineGameCoordinator {
  static const int _minConnectedPlayersForPhaseAdvance =
      minConnectedPlayersToAdvance;

  final GameRepository gameRepository;
  final TimeSyncService timeSyncService;

  late final SubmitHint _submitHint = SubmitHint(gameRepository);

  final StreamController<void> _voteAcceptedController =
      StreamController<void>.broadcast();

  /// Fires after the server accepted the current player's vote (for feedback
  /// cues only; never carries game state).
  Stream<void> get voteAccepted => _voteAcceptedController.stream;

  /// Server-synchronized current time, used by phase timers.
  DateTime get serverNow => timeSyncService.serverTime;

  /// Whether [serverNow] is sure enough to end a phase on.
  bool get isClockSettled => timeSyncService.isSettled;

  Future<void> settleClock() => timeSyncService.syncWithServer(maxRetries: 1);

  late final _subscriptions = GameSubscriptions(gameRepository, _tracker);

  @override
  int get activeOnlineGameSubscriptionCount => _subscriptions.activeCount;

  int _sessionGeneration = 0;
  String? _sessionRoomId;
  bool _closing = false;
  final _retryScheduler = GameRetryScheduler();
  static const _snapshotMerger = GameSnapshotMerger();

  /// Prevents double-tap from calling createNextRound twice (duplicate-key guard)
  bool _isCreatingRound = false;

  late final _roundFollower = RoundFollower(
    canFollow: () =>
        !_isClosed() &&
        (state is GameWaitingForRound || _followableState() != null),
    isClosed: () => isClosed,
    tryFollow: _tryFollowCurrentRound,
    retryScheduler: _retryScheduler,
    retryDelays: _loadRetryDelays,
    tracker: _tracker,
  );

  int _nonFatalMessageIdCounter = 0;
  int _errorIdCounter = 0;

  /// The current player's Supabase auth user ID — stored once at load so the
  /// view layer does not need to access Supabase directly.
  String _currentPlayerId = '';
  String get currentPlayerId => _currentPlayerId;

  final GameTracker _tracker;

  /// Waits between `loadGameState` attempts after a network failure; its
  /// length is the number of retries.
  final List<Duration> _loadRetryDelays;

  /// How long Game Over waits for the server's final scores before it shows
  /// the scores already on screen.
  final Duration _finalScoresTimeout;

  GameState _readState() => state;
  int _readSession() => _sessionGeneration;
  bool _isClosed() => _closing || isClosed;

  late final _loader = GameLoader(
    gameRepository,
    timeSyncService: timeSyncService,
    tracker: _tracker,
    retryScheduler: _retryScheduler,
    retryDelays: _loadRetryDelays,
    readState: _readState,
    readSession: _readSession,
    isClosed: _isClosed,
    beginLoad: _beginLoad,
    onLoaded: _emitSnapshot,
    onLoadError: _emitGameError,
    subscribe: _subscribeToGameUpdates,
    onUnavailable: _applyUnavailableRound,
  );

  late final _voting = GameVoting(
    gameRepository,
    tracker: _tracker,
    retryScheduler: _retryScheduler,
    retryDelays: _loadRetryDelays,
    readState: _readState,
    readSession: _readSession,
    isClosed: _isClosed,
    isClosing: () => _closing,
    onLoaded: emit,
    onInlineFailure: _emitInlineValidationMessage,
    onActionFailure: _emitActionFailure,
    onVoteAccepted: () {
      if (!_voteAcceptedController.isClosed) _voteAcceptedController.add(null);
    },
  );

  late final _ending = GameEnding(
    gameRepository,
    tracker: _tracker,
    finalScoresTimeout: _finalScoresTimeout,
    readState: _readState,
    readSession: _readSession,
    isClosed: _isClosed,
    onEnded: (ended) {
      unawaited(_subscriptions.cancel());
      emit(ended);
    },
    onActionFailure: _emitActionFailure,
  );

  GameCubit({
    required this.gameRepository,
    required this.timeSyncService,
    AnalyticsService analytics = const NoopAnalyticsService(),
    List<Duration> loadRetryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ],
    Duration finalScoresTimeout = const Duration(seconds: 3),
  }) : _tracker = GameTracker(analytics),
       _loadRetryDelays = loadRetryDelays,
       _finalScoresTimeout = finalScoresTimeout,
       super(GameInitial());

  /// Call after the player confirmed the leave-game dialog mid-game.
  void trackLeftEarly() {
    final current = state;
    if (current is! GameLoaded) return;
    _tracker.leftEarly(current.gameState);
  }

  Future<void> loadGameState({
    required String roomId,
    required String currentPlayerId,
    Map<String, int>? preservedScores,
  }) => _loader.loadGameState(roomId: roomId, currentPlayerId: currentPlayerId);

  int _beginLoad(String roomId, String playerId) {
    final session = ++_sessionGeneration;
    _sessionRoomId = roomId;
    _currentPlayerId = playerId;
    unawaited(_subscriptions.cancel());
    emit(GameLoading());
    return session;
  }

  @override
  Future<void> refreshGameStateOnResume({
    required String roomId,
    int maxRetries = 3,
  }) async {
    if (_isClosed() || roomId != _sessionRoomId || state is GameEnded) return;
    unawaited(timeSyncService.syncWithServer());
    await _refreshSnapshot(
      roomId,
      maxRetries: maxRetries,
      reconnectOnResume: true,
    );
  }

  Future<bool> _refreshSnapshot(
    String roomId, {
    int maxRetries = 1,
    bool reconnectOnResume = false,
  }) => _loader.refreshSnapshot(
    roomId: roomId,
    sessionRoomId: _sessionRoomId,
    currentPlayerId: _currentPlayerId,
    maxRetries: maxRetries,
    reconnectOnResume: reconnectOnResume,
  );

  bool get _isOnline => switch (state) {
    GameLoaded(:final gameState) => gameState.gameMode == 'online',
    GameWaitingForRound() => true,
    _ => false,
  };

  void setGameForeground(bool foreground) =>
      _subscriptions.setForeground(foreground);

  void _emitSnapshot(GameLoaded loaded) {
    emit(
      GameLoaded(
        loaded.gameState,
        isReconnecting: loaded.isReconnecting || _subscriptions.isRecovering,
      ),
    );
  }

  Future<void> _applyUnavailableRound(
    String roomId,
    OnlineRoundUnavailable result,
  ) async {
    if (result.finished) {
      await _ending.complete(roomId, snapshotPlayers: result.players);
      return;
    }
    final current = state;
    if (current is GameLoaded &&
        current.gameState.currentRound.roundNumber >= result.roundNumber) {
      _emitSnapshot(GameLoaded(current.gameState));
      return;
    }
    if (current is GameWaitingForRound &&
        current.roundNumber > result.roundNumber) {
      return;
    }
    emit(
      GameWaitingForRound(
        players: result.players,
        roundNumber: result.roundNumber,
        isReconnecting: _subscriptions.isRecovering,
      ),
    );
    if (current is! GameWaitingForRound) {
      _subscribeToGameUpdates(null, roomId: roomId);
    }
  }

  void _subscribeToGameUpdates(String? roundId, {required String roomId}) {
    unawaited(_replaceGameSubscriptions(roundId, roomId: roomId));
  }

  Future<void> _replaceGameSubscriptions(
    String? roundId, {
    required String roomId,
  }) {
    final session = _sessionGeneration;
    return _subscriptions.replace(
      roundId,
      roomId: roomId,
      isSessionCurrent: () => !_isClosed() && session == _sessionGeneration,
      onRound: _applyRoundUpdate,
      onPlayers: _applyPlayersUpdate,
      onRoomStatus: (status) {
        if (status != 'finished') {
          _roundFollower.request();
        } else if (state is GameLoaded || state is GameWaitingForRound) {
          unawaited(_ending.complete(roomId));
        }
      },
      onConnectionChanged: _onConnectionChanged,
      onRecover: _isOnline
          ? (resubscribe) async {
              final refresh = _refreshSnapshot(roomId);
              if (resubscribe) {
                final current = state;
                final roundId = current is GameLoaded
                    ? current.gameState.currentRound.id
                    : null;
                _subscribeToGameUpdates(roundId, roomId: roomId);
              }
              await refresh;
            }
          : null,
    );
  }

  void _onConnectionChanged(bool reconnecting) {
    final current = state;
    if (current is GameLoaded) {
      emit(GameLoaded(current.gameState, isReconnecting: reconnecting));
    } else if (current is GameWaitingForRound) {
      emit(
        GameWaitingForRound(
          players: current.players,
          roundNumber: current.roundNumber,
          isReconnecting: reconnecting,
        ),
      );
    }
  }

  void _applyPlayersUpdate(List<Player> players) {
    final current = state;
    if (current is GameLoaded) {
      emit(
        GameLoaded(
          _snapshotMerger.mergePlayers(current.gameState, players),
          isReconnecting: current.isReconnecting,
        ),
      );
    } else if (current is GameWaitingForRound) {
      emit(
        GameWaitingForRound(
          players: players,
          roundNumber: current.roundNumber,
          isReconnecting: current.isReconnecting,
        ),
      );
    }
  }

  void _applyRoundUpdate(RoundInfo incoming) {
    final current = state;
    if (isClosed || current is! GameLoaded) return;
    final merged = _snapshotMerger.mergeRound(current.gameState, incoming);
    if (merged == null) return;
    emit(GameLoaded(merged, isReconnecting: current.isReconnecting));
  }

  /// The loaded online state a follow-up may act on, or null. While the host
  /// creates the round itself the check is deferred until creation ends.
  GameLoaded? _followableState() {
    final current = state;
    if (_closing ||
        isClosed ||
        current is! GameLoaded ||
        current.gameState.gameMode != 'online') {
      return null;
    }
    if (_roundFollower.deferWhileCreating(_isCreatingRound)) return null;
    return current;
  }

  /// False only when a request failed and the check should be retried.
  Future<bool> _tryFollowCurrentRound() async {
    final room = _sessionRoomId;
    if (state is GameWaitingForRound && room != null && !_isClosed()) {
      return _refreshSnapshot(room);
    }
    final before = _followableState();
    if (before == null) return true;
    final roomId = before.gameState.roomId;
    final session = _sessionGeneration;

    final latest = await gameRepository.getCurrentRound(roomId: roomId);
    if (isClosed || session != _sessionGeneration) return true;
    final round = latest.fold((_) => null, (round) => round);
    if (round == null) {
      final code = latest.fold((failure) => failure.code, (_) => null);
      if (code == AppErrorCode.roundNotFound ||
          code == AppErrorCode.roundParticipantRequired) {
        return _refreshSnapshot(roomId);
      }
      return false;
    }
    final afterRound = _followableState();
    if (afterRound == null ||
        !isRoundAhead(round, afterRound.gameState.currentRound)) {
      return true;
    }

    final snapshot = await gameRepository.getGameState(
      roomId: roomId,
      currentPlayerId: _currentPlayerId,
    );
    if (isClosed || session != _sessionGeneration) return true;
    final fresh = snapshot.fold((_) => null, (game) => game);
    if (fresh == null) {
      final failure = snapshot.fold((failure) => failure, (_) => null);
      if (failure is OnlineRoundUnavailable && _followableState() != null) {
        await _applyUnavailableRound(roomId, failure);
        return true;
      }
      return false;
    }
    // Compare with the state as it is now: a resume refresh may have won.
    final current = _followableState();
    if (current == null ||
        !isRoundAhead(fresh.currentRound, current.gameState.currentRound)) {
      return true;
    }

    _tracker.addBreadcrumb(
      'followRound:loaded',
      data: {'roundId': fresh.currentRound.id},
    );
    emit(
      GameLoaded(
        fresh.copyWith(
          playerScores: higherScores(
            current.gameState.playerScores,
            fresh.playerScores,
          ),
        ),
        isReconnecting: current.isReconnecting,
      ),
    );
    await _replaceGameSubscriptions(fresh.currentRound.id, roomId: roomId);
    return true;
  }

  @override
  Future<bool> setCurrentPlayerPresence({
    required String roomId,
    required String userId,
    required bool isOnline,
  }) async {
    final result = await gameRepository.updateCurrentPlayerPresence(
      roomId: roomId,
      userId: userId,
      isOnline: isOnline,
    );
    return result.isRight();
  }

  // Submit a hint for the current round
  Future<void> sendHint({
    required String roundId,
    required String playerId,
    required String hint,
  }) async {
    if (isClosed) return;
    _tracker.addBreadcrumb(
      'sendHint:start',
      data: {'roundId': roundId, 'playerId': playerId},
    );

    final result = await _submitHint(
      roundId: roundId,
      playerId: playerId,
      hint: hint,
    );

    if (isClosed) return;
    result.fold(
      (failure) {
        _tracker.addBreadcrumb(
          'sendHint:failure',
          data: {
            'roundId': roundId,
            'playerId': playerId,
            'error': failure.message,
          },
        );
        _emitActionFailure(failure.code);
      },
      (_) {
        // The safe round revision stream reloads the complete snapshot.
      },
    );
  }

  Future<bool> sendVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) => _voting.sendVote(
    roundId: roundId,
    voterId: voterId,
    votedPlayerId: votedPlayerId,
  );

  // Advance to next phase (Host only)
  Future<bool> progressPhase(String roundId) async {
    if (_isClosed()) return false;
    _tracker.addBreadcrumb('progressPhase:start', data: {'roundId': roundId});

    // Non-fatal guard: skip/advance is allowed only with >= 2 connected players
    final currentState = state;
    if (currentState is GameLoaded) {
      final connectedPlayers = connectedPlayersForRound(
        game: currentState.gameState,
        roundId: roundId,
      );
      if (connectedPlayers < _minConnectedPlayersForPhaseAdvance) {
        _emitInlineValidationMessage(
          currentState,
          AppErrorCode.notEnoughPlayersToAdvance,
        );
        return false;
      }
    }

    if (currentState is! GameLoaded) return false;
    if (currentState.gameState.currentRound.phase == GamePhase.voting) {
      return finalizeVoting(roundId, 'host_skip');
    }

    final session = _sessionGeneration;
    final result = await gameRepository.advanceToVoting(roundId: roundId);

    if (_isClosed() || session != _sessionGeneration) return false;
    return result.fold(
      (failure) {
        _tracker.addBreadcrumb(
          'progressPhase:failure',
          data: {'roundId': roundId, 'error': failure.message},
        );
        if (state case GameLoaded(
          :final gameState,
        ) when gameState.currentRound.id == roundId) {
          _emitActionFailure(failure.code);
        }
        return false;
      },
      (round) {
        // The reply has no revision: it may only move the phase forward, never
        // replace newer same-phase data that Realtime already showed.
        final latest = state;
        if (latest is GameLoaded &&
            round.phase.index <= latest.gameState.currentRound.phase.index) {
          return true;
        }
        _applyRoundUpdate(round);
        return true;
      },
    );
  }

  Future<bool> finalizeVoting(String roundId, String reason) async {
    final session = _sessionGeneration;
    final accepted = await _voting.finalizeVoting(roundId, reason);
    final current = state;
    if (accepted &&
        session == _sessionGeneration &&
        _isOnline &&
        current is GameLoaded &&
        current.gameState.currentRound.id == roundId) {
      final roomId = current.gameState.roomId;
      if (!await _refreshSnapshot(roomId)) {
        unawaited(_readUntilMovedOn(roomId, roundId, session));
      }
    }
    return accepted;
  }

  /// The server accepted the command but the read failed and Realtime may be
  /// silent: keep reading (never re-sending) until the screen moves on.
  Future<void> _readUntilMovedOn(
    String roomId,
    String roundId,
    int session,
  ) async {
    final shown = state;
    if (shown is! GameLoaded) return;
    final phase = shown.gameState.currentRound.phase;
    for (var attempt = 0; ; attempt++) {
      await _retryScheduler.wait(
        Duration(seconds: const [1, 2, 4, 8, 15][attempt.clamp(0, 4)]),
      );
      final current = state;
      if (_isClosed() ||
          session != _sessionGeneration ||
          current is! GameLoaded ||
          current.gameState.currentRound.id != roundId ||
          current.gameState.currentRound.phase != phase) {
        return;
      }
      if (await _refreshSnapshot(roomId)) return;
    }
  }

  // Create a new round (Host only)
  Future<bool> createNewRound({
    required String roomId,
    required int roundNumber,
  }) async {
    if (isClosed || _isCreatingRound) return false;
    final session = _sessionGeneration;
    _isCreatingRound = true;
    _tracker.addBreadcrumb(
      'createNewRound:start',
      data: {'roomId': roomId, 'roundNumber': roundNumber},
    );

    try {
      final result = await gameRepository.createNextRound(
        roomId: roomId,
        expectedRoundNumber: roundNumber,
      );

      if (isClosed || session != _sessionGeneration) return false;
      var succeeded = false;
      await result.fold(
        (failure) {
          _tracker.addBreadcrumb(
            'createNewRound:failure',
            data: {
              'roomId': roomId,
              'roundNumber': roundNumber,
              'error': failure.message,
            },
          );
          _emitActionFailure(failure.code);
        },
        (newRound) async {
          final loaded = state;
          if (loaded is! GameLoaded ||
              loaded.gameState.roomId != roomId ||
              newRound.roomId != roomId) {
            return;
          }
          final shown = loaded.gameState.currentRound;
          if (shown.id == newRound.id) {
            succeeded = true;
            return;
          }
          if (!isRoundAhead(newRound, shown)) return;
          emit(
            GameLoaded(
              loaded.gameState.copyWith(currentRound: newRound),
              isReconnecting: loaded.isReconnecting,
            ),
          );
          await _replaceGameSubscriptions(newRound.id, roomId: roomId);
          succeeded = true;
        },
      );
      return succeeded;
    } finally {
      _isCreatingRound = false;
      _roundFollower.roundCreationFinished();
    }
  }

  // Adjust round timer by adding additional seconds (for local mode role reveals)
  Future<void> adjustRoundTimer({
    required String roundId,
    required int additionalSeconds,
  }) async {
    if (isClosed) return;
    _tracker.addBreadcrumb(
      'adjustRoundTimer:start',
      data: {'roundId': roundId, 'additionalSeconds': additionalSeconds},
    );

    final result = await gameRepository.extendLocalRoleReveal(
      roundId: roundId,
      seconds: additionalSeconds,
    );

    if (isClosed) return;
    result.fold(
      (failure) {
        _tracker.addBreadcrumb(
          'adjustRoundTimer:failure',
          data: {'roundId': roundId, 'error': failure.message},
        );
      },
      (_) {
        _tracker.addBreadcrumb(
          'adjustRoundTimer:success',
          data: {'roundId': roundId, 'seconds': additionalSeconds},
        );
      },
    );
  }

  /// Ends the game (host only). True once Game Over has been emitted; false
  /// when the server refused, which keeps the game open with a message.
  Future<bool> finishGame(String roomId) => _ending.finishGame(roomId);

  /// Recoverable action failures keep the visible game (snackbar via
  /// [GameLoaded.nonFatalMessage]); only fall back to [GameError] when there is
  /// no loaded state to preserve.
  void _emitActionFailure(AppErrorCode code) {
    final current = state;
    if (current is GameLoaded) {
      _emitInlineValidationMessage(current, code);
      return;
    }
    _emitGameError(code);
  }

  void _emitGameError(AppErrorCode code) {
    _errorIdCounter++;
    emit(GameError(code, errorId: _errorIdCounter));
  }

  void _emitInlineValidationMessage(
    GameLoaded currentState,
    AppErrorCode code,
  ) {
    _nonFatalMessageIdCounter++;
    emit(
      GameLoaded(
        currentState.gameState,
        isReconnecting: currentState.isReconnecting,
        nonFatalError: code,
        nonFatalMessageId: _nonFatalMessageIdCounter,
      ),
    );
  }

  @override
  Future<void> close() async {
    _closing = true;
    _sessionGeneration++;
    _retryScheduler.dispose();
    await _subscriptions.cancel();
    await _voteAcceptedController.close();
    await super.close();
  }
}
