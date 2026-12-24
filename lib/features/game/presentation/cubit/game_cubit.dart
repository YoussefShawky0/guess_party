import 'dart:async';
import 'dart:math' show max;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart'
    as entity;
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/domain/usecases/submit_hint.dart';
import 'package:guess_party/features/game/domain/usecases/submit_vote.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:guess_party/features/game/presentation/coordinators/online_game_coordinator.dart';

part 'game_state.dart';

typedef GameStateEntity = entity.GameState;

class GameCubit extends Cubit<GameState> implements OnlineGameCoordinator {
  static const int _minConnectedPlayersForPhaseAdvance =
      minConnectedPlayersToAdvance;

  final GameRepository gameRepository;
  final TimeSyncService timeSyncService;

  // Hint/vote validation lives in these use cases; every other game command
  // goes straight to the repository.
  late final SubmitHint _submitHint = SubmitHint(gameRepository);
  late final SubmitVote _submitVote = SubmitVote(gameRepository);

  final StreamController<void> _voteAcceptedController =
      StreamController<void>.broadcast();

  /// Fires after the server accepted the current player's vote (for feedback
  /// cues only; never carries game state).
  Stream<void> get voteAccepted => _voteAcceptedController.stream;

  /// Server-synchronized current time, used by phase timers.
  DateTime get serverNow => timeSyncService.serverTime;

  StreamSubscription? _roundSubscription;
  StreamSubscription? _playersSubscription;
  StreamSubscription? _roomStatusSubscription;

  @override
  int get activeOnlineGameSubscriptionCount =>
      (_roundSubscription == null ? 0 : 1) +
      (_playersSubscription == null ? 0 : 1) +
      (_roomStatusSubscription == null ? 0 : 1);

  /// Incremented every time subscriptions are replaced (or the cubit closes) so
  /// a stale concurrent replacement never assigns or leaks streams.
  int _subscriptionGeneration = 0;

  /// Prevents double-tap from calling createNextRound twice (duplicate-key guard)
  bool _isCreatingRound = false;

  /// Single-flight state of the online round follow-up (see
  /// [_requestRoundFollow]).
  bool _followRunning = false;
  bool _followAgain = false;
  bool _followSkippedWhileCreating = false;

  final Set<String> _finalizingRoundIds = <String>{};
  int _nonFatalMessageIdCounter = 0;
  int _errorIdCounter = 0;

  /// The current player's Supabase auth user ID — stored once at load so the
  /// view layer does not need to access Supabase directly.
  String _currentPlayerId = '';
  String get currentPlayerId => _currentPlayerId;

  final AnalyticsService _analytics;

  /// Waits between `loadGameState` attempts after a network failure; its
  /// length is the number of retries.
  final List<Duration> _loadRetryDelays;
  bool _gameStartedLogged = false;

  GameCubit({
    required this.gameRepository,
    required this.timeSyncService,
    AnalyticsService analytics = const NoopAnalyticsService(),
    List<Duration> loadRetryDelays = const [
      Duration(seconds: 1),
      Duration(seconds: 2),
      Duration(seconds: 4),
    ],
  }) : _analytics = analytics,
       _loadRetryDelays = loadRetryDelays,
       super(GameInitial());

  /// Logged once per cubit, when the first round of a game is loaded.
  void _trackGameStarted(GameStateEntity game) {
    if (_gameStartedLogged || game.currentRound.roundNumber != 1) return;
    _gameStartedLogged = true;
    _analytics.track(
      GameStartedEvent(
        mode: game.gameMode,
        category: game.category,
        players: game.players.length,
        rounds: game.totalRounds,
      ),
    );
  }

  void _trackGameFinished(GameState snapshot) {
    if (snapshot is! GameLoaded) return;
    final game = snapshot.gameState;
    _analytics.track(
      GameFinishedEvent(
        mode: game.gameMode,
        category: game.category,
        rounds: game.totalRounds,
      ),
    );
  }

  /// Call after the player confirmed the leave-game dialog mid-game.
  void trackLeftEarly() {
    final current = state;
    if (current is! GameLoaded) return;
    _analytics.track(
      GameLeftEarlyEvent(
        mode: current.gameState.gameMode,
        phase: current.gameState.currentRound.phase.name,
      ),
    );
  }

  void _addBreadcrumb(String message, {Map<String, Object?> data = const {}}) {
    Sentry.addBreadcrumb(
      Breadcrumb(
        category: 'game',
        message: message,
        level: SentryLevel.info,
        data: data,
      ),
    );
  }

  // Load initial game state for a room
  Future<void> loadGameState({
    required String roomId,
    required String currentPlayerId,
    Map<String, int>? preservedScores,
  }) async {
    if (isClosed) return;
    _addBreadcrumb('loadGameState:start', data: {'roomId': roomId});
    _currentPlayerId = currentPlayerId;
    emit(GameLoading());

    // Sync time with server for accurate timer calculations
    final synced = await timeSyncService.syncWithServer();
    if (!synced) {
      _addBreadcrumb(
        'loadGameState:timeSyncFailed',
        data: {'roomId': roomId, 'fallback': 'local_time'},
      );
    }

    // A brief connection drop at round start must not eject the players, so
    // network failures are retried while the screen stays in GameLoading.
    var attempt = 0;
    while (true) {
      attempt++;
      final result = await gameRepository.getGameState(
        roomId: roomId,
        currentPlayerId: currentPlayerId,
      );
      if (isClosed) return;

      final failure = result.fold<Failure?>((f) => f, (_) => null);
      if (failure != null) {
        _addBreadcrumb(
          'loadGameState:failure',
          data: {
            'roomId': roomId,
            'error': failure.message,
            'attempt': attempt,
          },
        );
        final retryIndex = attempt - 1;
        if (failure.code == AppErrorCode.network &&
            retryIndex < _loadRetryDelays.length) {
          await Future<void>.delayed(_loadRetryDelays[retryIndex]);
          if (isClosed) return;
          continue;
        }
        _errorIdCounter++;
        emit(GameError(failure.code, errorId: _errorIdCounter));
        return;
      }

      final stateToEmit = result.getOrElse(
        () => throw StateError('unreachable'),
      );
      _addBreadcrumb(
        'loadGameState:success',
        data: {'roomId': roomId, 'roundId': stateToEmit.currentRound.id},
      );
      emit(GameLoaded(stateToEmit));
      _trackGameStarted(stateToEmit);
      _subscribeToGameUpdates(
        stateToEmit.currentRound.id,
        roomId: stateToEmit.roomId,
      );
      return;
    }
  }

  /// Refresh game state when app is resumed.
  /// Keeps current UI state on transient network failures and retries silently.
  @override
  Future<void> refreshGameStateOnResume({
    required String roomId,
    int maxRetries = 3,
  }) async {
    if (isClosed || _currentPlayerId.isEmpty) return;

    final previousState = state;
    if (previousState is GameLoaded) {
      emit(GameLoaded(previousState.gameState, isReconnecting: true));
    }

    _addBreadcrumb(
      'resumeRefresh:start',
      data: {'roomId': roomId, 'maxRetries': maxRetries},
    );

    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      final result = await gameRepository.getGameState(
        roomId: roomId,
        currentPlayerId: _currentPlayerId,
      );

      if (isClosed) return;

      final succeeded = result.fold((_) => false, (_) => true);
      if (succeeded) {
        final refreshed = result.fold((_) => null, (value) => value);
        if (refreshed != null) {
          final mergedState = refreshed;

          _addBreadcrumb(
            'resumeRefresh:success',
            data: {
              'roomId': roomId,
              'attempt': attempt,
              'roundId': mergedState.currentRound.id,
            },
          );

          emit(GameLoaded(mergedState, isReconnecting: false));
          _subscribeToGameUpdates(
            mergedState.currentRound.id,
            roomId: mergedState.roomId,
          );
        }
        return;
      }

      final failure = result.fold((value) => value, (_) => null);
      _addBreadcrumb(
        'resumeRefresh:failure',
        data: {
          'roomId': roomId,
          'attempt': attempt,
          'error': failure?.message ?? 'unknown error',
        },
      );

      if (attempt < maxRetries) {
        await Future.delayed(Duration(seconds: attempt));
      } else if (previousState is! GameLoaded) {
        // If there is no previously visible game state, show the error.
        _errorIdCounter++;
        emit(
          GameError(
            failure?.code ?? AppErrorCode.network,
            errorId: _errorIdCounter,
          ),
        );
      } else {
        emit(GameLoaded(previousState.gameState, isReconnecting: false));
      }
    }
  }

  // Subscribe to real-time game updates
  void _subscribeToGameUpdates(String roundId, {required String roomId}) {
    unawaited(_replaceGameSubscriptions(roundId, roomId: roomId));
  }

  Future<void> _replaceGameSubscriptions(
    String roundId, {
    required String roomId,
  }) async {
    _addBreadcrumb('subscribeToGameUpdates', data: {'roundId': roundId});
    final generation = ++_subscriptionGeneration;
    final previous = <StreamSubscription?>[
      _roundSubscription,
      _playersSubscription,
      _roomStatusSubscription,
    ];
    _roundSubscription = null;
    _playersSubscription = null;
    _roomStatusSubscription = null;
    await Future.wait<void>([
      for (final subscription in previous)
        if (subscription != null) subscription.cancel(),
    ]);
    // A newer replacement (or close) superseded this one while cancelling.
    if (isClosed || generation != _subscriptionGeneration) return;

    _roundSubscription = gameRepository
        .watchRoundUpdates(roundId: roundId)
        .listen((updatedRound) {
          if (!isClosed && state is GameLoaded) {
            final loadedState = state as GameLoaded;
            final currentState = loadedState.gameState;
            final updatedGameState = currentState.copyWith(
              currentRound: updatedRound,
            );
            emit(
              GameLoaded(
                updatedGameState,
                isReconnecting: loadedState.isReconnecting,
              ),
            );
          }
        });

    _playersSubscription = gameRepository
        .watchRoomPlayers(roomId: roomId)
        .listen((players) {
          if (!isClosed && state is GameLoaded) {
            final loadedState = state as GameLoaded;
            final game = loadedState.gameState;
            final updatedGameState = game.copyWith(
              players: players,
              playerScores: _higherScores(game.playerScores, {
                for (final player in players) player.id: player.score,
              }),
            );
            emit(
              GameLoaded(
                updatedGameState,
                isReconnecting: loadedState.isReconnecting,
              ),
            );
          }
        });

    _roomStatusSubscription = gameRepository
        .watchRoomStatus(roomId: roomId)
        .listen((status) {
          if (status != 'finished') {
            _requestRoundFollow();
          } else if (!isClosed && state is GameLoaded) {
            final loaded = state as GameLoaded;
            _trackGameFinished(loaded);
            emit(
              GameEnded(
                players: loaded.gameState.players,
                playerScores: loaded.gameState.playerScores,
              ),
            );
          }
        });
  }

  /// `rooms` also changes when the host starts a new round, so every
  /// non-final status event makes an online guest check whether the server
  /// has moved past its round. One check runs at a time; events arriving
  /// meanwhile cause exactly one more.
  void _requestRoundFollow() {
    if (_followableState() == null) return;
    if (_followRunning) {
      _followAgain = true;
      return;
    }
    _followRunning = true;
    unawaited(_runRoundFollow());
  }

  Future<void> _runRoundFollow() async {
    try {
      do {
        _followAgain = false;
        await _followCurrentRound();
      } while (_followAgain && !isClosed);
    } finally {
      _followRunning = false;
    }
  }

  /// The loaded online state a follow-up may act on, or null. While the host
  /// creates the round itself the check is deferred until creation ends.
  GameLoaded? _followableState() {
    final current = state;
    if (isClosed ||
        current is! GameLoaded ||
        current.gameState.gameMode != 'online') {
      return null;
    }
    if (_isCreatingRound) {
      _followSkippedWhileCreating = true;
      return null;
    }
    return current;
  }

  Future<void> _followCurrentRound() async {
    for (var attempt = 0; ; attempt++) {
      if (await _tryFollowCurrentRound()) return;
      if (attempt >= _loadRetryDelays.length) {
        _addBreadcrumb('followRound:gaveUp', data: {'attempts': attempt + 1});
        return;
      }
      await Future<void>.delayed(_loadRetryDelays[attempt]);
    }
  }

  /// False only when a request failed and the check should be retried.
  Future<bool> _tryFollowCurrentRound() async {
    final before = _followableState();
    if (before == null) return true;
    final roomId = before.gameState.roomId;

    final latest = await gameRepository.getCurrentRound(roomId: roomId);
    final round = latest.fold((_) => null, (round) => round);
    if (round == null) return false;
    final afterRound = _followableState();
    if (afterRound == null || !_isAhead(round, afterRound)) return true;

    final snapshot = await gameRepository.getGameState(
      roomId: roomId,
      currentPlayerId: _currentPlayerId,
    );
    final fresh = snapshot.fold((_) => null, (game) => game);
    if (fresh == null) return false;
    // Compare with the state as it is now: a resume refresh may have won.
    final current = _followableState();
    if (current == null || !_isAhead(fresh.currentRound, current)) return true;

    _addBreadcrumb(
      'followRound:loaded',
      data: {'roundId': fresh.currentRound.id},
    );
    emit(
      GameLoaded(
        fresh.copyWith(
          playerScores: _higherScores(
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

  static bool _isAhead(RoundInfo round, GameLoaded loaded) {
    final shown = loaded.gameState.currentRound;
    return round.id != shown.id && round.roundNumber > shown.roundNumber;
  }

  /// Scores only grow inside a game (`finalize_voting` adds 0/10/20), so the
  /// higher value is the newer one; this keeps a players event sent before
  /// finalizing from undoing the host's scores. Missing players keep theirs.
  static Map<String, int> _higherScores(
    Map<String, int> current,
    Map<String, int> incoming,
  ) => {
    ...current,
    for (final entry in incoming.entries)
      entry.key: max(current[entry.key] ?? 0, entry.value),
  };

  /// Realtime may drop the event showing an accepted vote, which would leave
  /// the voter waiting; read the round once (twice on failure) to confirm it.
  Future<void> _confirmVote(String roundId, String voterId) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      if (attempt > 0) {
        await Future<void>.delayed(
          _loadRetryDelays.isEmpty ? Duration.zero : _loadRetryDelays.first,
        );
      }
      final before = _awaitingVote(roundId, voterId);
      if (before == null) return;

      final result = await gameRepository.getCurrentRound(
        roomId: before.gameState.roomId,
      );
      final fetched = result.fold((_) => null, (round) => round);
      if (fetched == null) continue;

      final current = _awaitingVote(roundId, voterId);
      // Votes are masked server-side; online a player only sees their own.
      final vote = fetched.id == roundId
          ? fetched.getPlayerVote(voterId)
          : null;
      if (current == null || vote == null) return;
      // Merge only this vote. A state lacking the voter's own vote is older
      // than this snapshot, and both counts depend on presence, so they are
      // taken together from the snapshot.
      final round = current.gameState.currentRound;
      emit(
        GameLoaded(
          current.gameState.copyWith(
            currentRound: round.copyWith(
              playerVotes: {...round.playerVotes, voterId: vote},
              submittedVoteCount: fetched.submittedVoteCount,
              requiredVoteCount: fetched.requiredVoteCount,
            ),
          ),
          isReconnecting: current.isReconnecting,
        ),
      );
      return;
    }
    _addBreadcrumb('confirmVote:gaveUp', data: {'roundId': roundId});
  }

  /// The loaded state while it still waits for [voterId]'s vote in [roundId].
  GameLoaded? _awaitingVote(String roundId, String voterId) {
    final current = state;
    if (isClosed || current is! GameLoaded) return null;
    final round = current.gameState.currentRound;
    if (round.id != roundId ||
        round.phase != GamePhase.voting ||
        round.getPlayerVote(voterId) != null) {
      return null;
    }
    return current;
  }

  @override
  Future<void> setCurrentPlayerPresence({
    required String roomId,
    required String userId,
    required bool isOnline,
  }) async {
    await gameRepository.updateCurrentPlayerPresence(
      roomId: roomId,
      userId: userId,
      isOnline: isOnline,
    );
  }

  // Submit a hint for the current round
  Future<void> sendHint({
    required String roundId,
    required String playerId,
    required String hint,
  }) async {
    if (isClosed) return;
    _addBreadcrumb(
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
        _addBreadcrumb(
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

  // Submit a vote for a player
  Future<bool> sendVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async {
    if (isClosed) return false;
    if (voterId == votedPlayerId) {
      _addBreadcrumb(
        'sendVote:blockedSelfVote',
        data: {'roundId': roundId, 'voterId': voterId},
      );
      final currentState = state;
      if (currentState is GameLoaded) {
        _emitInlineValidationMessage(currentState, AppErrorCode.selfVote);
      }
      return false;
    }

    _addBreadcrumb(
      'sendVote:start',
      data: {'roundId': roundId, 'voterId': voterId},
    );

    final result = await _submitVote(
      roundId: roundId,
      voterId: voterId,
      votedPlayerId: votedPlayerId,
    );

    if (isClosed) return result.isRight();
    return result.fold(
      (failure) {
        if (failure.code == AppErrorCode.selfVote) {
          _addBreadcrumb(
            'sendVote:selfVoteValidation',
            data: {'roundId': roundId, 'voterId': voterId},
          );
          final latestState = state;
          if (latestState is GameLoaded) {
            _emitInlineValidationMessage(latestState, AppErrorCode.selfVote);
          }
          return false;
        }

        _addBreadcrumb(
          'sendVote:failure',
          data: {
            'roundId': roundId,
            'voterId': voterId,
            'error': failure.message,
          },
        );
        _emitActionFailure(failure.code);
        return false;
      },
      (_) {
        unawaited(_confirmVote(roundId, voterId));
        if (!_voteAcceptedController.isClosed) {
          _voteAcceptedController.add(null);
        }
        return true;
      },
    );
  }

  // Advance to next phase (Host only)
  Future<void> progressPhase(String roundId) async {
    if (isClosed) return;
    _addBreadcrumb('progressPhase:start', data: {'roundId': roundId});

    // Non-fatal guard: skip/advance is allowed only with >= 2 connected players
    final currentState = state;
    if (currentState is GameLoaded) {
      final connectedPlayers = _connectedPlayersForCurrentRound(
        gameLoaded: currentState,
        roundId: roundId,
      );
      if (connectedPlayers < _minConnectedPlayersForPhaseAdvance) {
        _emitInlineValidationMessage(
          currentState,
          AppErrorCode.notEnoughPlayersToAdvance,
        );
        return;
      }
    }

    if (currentState is! GameLoaded) return;
    if (currentState.gameState.currentRound.phase == GamePhase.voting) {
      await finalizeVoting(roundId, 'host_skip');
      return;
    }

    final result = await gameRepository.advanceToVoting(roundId: roundId);

    if (isClosed) return;
    result.fold(
      (failure) {
        _addBreadcrumb(
          'progressPhase:failure',
          data: {'roundId': roundId, 'error': failure.message},
        );
        _emitActionFailure(failure.code);
      },
      (updatedRound) {
        // Update the current state with new round info
        if (state is GameLoaded) {
          final loadedState = state as GameLoaded;
          final currentState = loadedState.gameState;
          final updatedGameState = currentState.copyWith(
            currentRound: updatedRound,
          );
          emit(
            GameLoaded(
              updatedGameState,
              isReconnecting: loadedState.isReconnecting,
            ),
          );
        }
      },
    );
  }

  Future<void> finalizeVoting(String roundId, String reason) async {
    if (isClosed || !_finalizingRoundIds.add(roundId)) return;
    _addBreadcrumb(
      'finalizeVoting:start',
      data: {'roundId': roundId, 'reason': reason},
    );

    try {
      final result = await gameRepository.finalizeVoting(
        roundId: roundId,
        reason: reason,
      );
      if (isClosed) return;

      result.fold(
        (failure) {
          _addBreadcrumb(
            'finalizeVoting:failure',
            data: {'roundId': roundId, 'error': failure.message},
          );
          final current = state;
          if (current is GameLoaded) {
            _emitInlineValidationMessage(current, failure.code);
          }
        },
        (finalized) {
          if (state is GameLoaded) {
            final loadedState = state as GameLoaded;
            final updatedGameState = loadedState.gameState.copyWith(
              playerScores: finalized.scores,
            );
            emit(
              GameLoaded(
                updatedGameState,
                isReconnecting: loadedState.isReconnecting,
              ),
            );
          }
        },
      );
    } finally {
      _finalizingRoundIds.remove(roundId);
    }
  }

  // Create a new round (Host only)
  Future<bool> createNewRound({
    required String roomId,
    required int roundNumber,
  }) async {
    if (isClosed || _isCreatingRound) return false;
    _isCreatingRound = true;
    _addBreadcrumb(
      'createNewRound:start',
      data: {'roomId': roomId, 'roundNumber': roundNumber},
    );

    try {
      final result = await gameRepository.createNextRound(
        roomId: roomId,
        expectedRoundNumber: roundNumber,
      );

      if (isClosed) return false;
      var succeeded = false;
      await result.fold(
        (failure) {
          _addBreadcrumb(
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
          if (state is GameLoaded) {
            final loaded = state as GameLoaded;
            emit(
              GameLoaded(
                loaded.gameState.copyWith(currentRound: newRound),
                isReconnecting: loaded.isReconnecting,
              ),
            );
          }
          await _replaceGameSubscriptions(newRound.id, roomId: roomId);
          succeeded = true;
        },
      );
      return succeeded;
    } finally {
      _isCreatingRound = false;
      // A room event skipped during creation is checked now; after a success
      // it finds the same round and stops without loading.
      if (_followSkippedWhileCreating) {
        _followSkippedWhileCreating = false;
        _requestRoundFollow();
      }
    }
  }

  // Adjust round timer by adding additional seconds (for local mode role reveals)
  Future<void> adjustRoundTimer({
    required String roundId,
    required int additionalSeconds,
  }) async {
    if (isClosed) return;
    _addBreadcrumb(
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
        _addBreadcrumb(
          'adjustRoundTimer:failure',
          data: {'roundId': roundId, 'error': failure.message},
        );
      },
      (_) {
        _addBreadcrumb(
          'adjustRoundTimer:success',
          data: {'roundId': roundId, 'seconds': additionalSeconds},
        );
      },
    );
  }

  // End the game (Host only)
  Future<void> finishGame(String roomId) async {
    if (isClosed) return;
    _addBreadcrumb('finishGame:start', data: {'roomId': roomId});

    final snapshot = state;
    final result = await gameRepository.finishGame(roomId: roomId);

    if (isClosed) return;
    result.fold(
      (failure) {
        _addBreadcrumb(
          'finishGame:failure',
          data: {'roomId': roomId, 'error': failure.message},
        );
        _emitActionFailure(failure.code);
      },
      (_) {
        final players = snapshot is GameLoaded
            ? snapshot.gameState.players
            : <Player>[];
        final scores = snapshot is GameLoaded
            ? snapshot.gameState.playerScores
            : <String, int>{};
        _trackGameFinished(snapshot);
        emit(GameEnded(players: players, playerScores: scores));
      },
    );
  }

  int _connectedPlayersForCurrentRound({
    required GameLoaded gameLoaded,
    required String roundId,
  }) {
    final currentRound = gameLoaded.gameState.currentRound;
    final roundPlayerIds = currentRound.id == roundId
        ? currentRound.playerIds.toSet()
        : <String>{};

    return gameLoaded.gameState.players
        .where(
          (player) =>
              player.isOnline &&
              (roundPlayerIds.isEmpty || roundPlayerIds.contains(player.id)),
        )
        .length;
  }

  /// Recoverable action failures keep the visible game (snackbar via
  /// [GameLoaded.nonFatalMessage]); only fall back to [GameError] when there is
  /// no loaded state to preserve.
  void _emitActionFailure(AppErrorCode code) {
    final current = state;
    if (current is GameLoaded) {
      _emitInlineValidationMessage(current, code);
      return;
    }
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
    _subscriptionGeneration++;
    await _roundSubscription?.cancel();
    await _playersSubscription?.cancel();
    await _roomStatusSubscription?.cancel();
    _roundSubscription = null;
    _playersSubscription = null;
    _roomStatusSubscription = null;
    await _voteAcceptedController.close();
    await super.close();
  }
}
