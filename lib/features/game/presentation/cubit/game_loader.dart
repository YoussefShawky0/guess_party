import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/game/domain/entities/online_round_unavailable.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_state.dart';
import 'package:guess_party/features/game/presentation/cubit/game_retry_scheduler.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';
import 'package:guess_party/features/game/presentation/cubit/game_snapshot_merger.dart';

/// Fetches game snapshots for initial load and resume, with bounded retries.
class GameLoader {
  GameLoader(
    this._repository, {
    required TimeSyncService timeSyncService,
    required GameTracker tracker,
    required GameRetryScheduler retryScheduler,
    required List<Duration> retryDelays,
    required GameState Function() readState,
    required int Function() readSession,
    required bool Function() isClosed,
    required int Function(String roomId, String playerId) beginLoad,
    required void Function(GameLoaded) onLoaded,
    required void Function(AppErrorCode) onLoadError,
    required void Function(String? roundId, {required String roomId}) subscribe,
    required Future<void> Function(String roomId, OnlineRoundUnavailable result)
    onUnavailable,
  }) : _timeSyncService = timeSyncService,
       _tracker = tracker,
       _retryScheduler = retryScheduler,
       _loadRetryDelays = retryDelays,
       _readState = readState,
       _readSession = readSession,
       _isClosed = isClosed,
       _beginLoad = beginLoad,
       _onLoaded = onLoaded,
       _onLoadError = onLoadError,
       _subscribe = subscribe,
       _onUnavailable = onUnavailable;

  final GameRepository _repository;
  final TimeSyncService _timeSyncService;
  final GameTracker _tracker;
  final GameRetryScheduler _retryScheduler;
  final List<Duration> _loadRetryDelays;
  final GameState Function() _readState;
  final int Function() _readSession;
  final bool Function() _isClosed;
  final int Function(String roomId, String playerId) _beginLoad;
  final void Function(GameLoaded) _onLoaded;
  final void Function(AppErrorCode) _onLoadError;
  final void Function(String? roundId, {required String roomId}) _subscribe;
  final Future<void> Function(String roomId, OnlineRoundUnavailable result)
  _onUnavailable;
  static const _snapshotMerger = GameSnapshotMerger();

  int _resumeGeneration = 0;

  // Load initial game state for a room
  Future<void> loadGameState({
    required String roomId,
    required String currentPlayerId,
  }) async {
    if (_isClosed()) return;
    _tracker.addBreadcrumb('loadGameState:start', data: {'roomId': roomId});
    final session = _beginLoad(roomId, currentPlayerId);

    // Sync time with server for accurate timer calculations
    final synced = await _timeSyncService.syncWithServer();
    if (!synced) {
      _tracker.addBreadcrumb(
        'loadGameState:timeSyncFailed',
        data: {'roomId': roomId, 'fallback': 'local_time'},
      );
    }

    if (_isClosed() || session != _readSession()) return;

    // A brief connection drop at round start must not eject the players, so
    // network failures are retried while the screen stays in GameLoading.
    var attempt = 0;
    while (true) {
      attempt++;
      final result = await _repository.getGameState(
        roomId: roomId,
        currentPlayerId: currentPlayerId,
      );
      if (_isClosed() || session != _readSession()) return;
      final current = _readState();
      if (current is GameLoaded ||
          current is GameWaitingForRound ||
          current is GameEnded) {
        return;
      }

      final failure = result.fold<Failure?>((f) => f, (_) => null);
      if (failure is OnlineRoundUnavailable) {
        await _onUnavailable(roomId, failure);
        return;
      }
      if (failure != null) {
        _tracker.addBreadcrumb(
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
          await _retryScheduler.wait(_loadRetryDelays[retryIndex]);
          if (_isClosed() || session != _readSession()) return;
          continue;
        }
        _onLoadError(failure.code);
        return;
      }

      final stateToEmit = result.getOrElse(
        () => throw StateError('unreachable'),
      );
      _tracker.addBreadcrumb(
        'loadGameState:success',
        data: {'roomId': roomId, 'roundId': stateToEmit.currentRound.id},
      );
      _onLoaded(GameLoaded(stateToEmit));
      _tracker.gameStarted(stateToEmit);
      _subscribe(stateToEmit.currentRound.id, roomId: stateToEmit.roomId);
      return;
    }
  }

  Future<bool> refreshSnapshot({
    required String roomId,
    required String? sessionRoomId,
    required String currentPlayerId,
    required int maxRetries,
    bool reconnectOnResume = false,
  }) async {
    if (_isClosed() ||
        currentPlayerId.isEmpty ||
        roomId != sessionRoomId ||
        maxRetries < 1 ||
        _readState() is GameEnded) {
      return false;
    }

    final session = _readSession();
    final request = ++_resumeGeneration;
    bool isCurrent() =>
        !_isClosed() &&
        session == _readSession() &&
        request == _resumeGeneration &&
        _readState() is! GameEnded;

    final previous = _readState();
    if (reconnectOnResume && previous is GameLoaded) {
      _onLoaded(GameLoaded(previous.gameState, isReconnecting: true));
    }

    for (var attempt = 1; attempt <= maxRetries && isCurrent(); attempt++) {
      final before = _readState();
      final result = await _repository.getGameState(
        roomId: roomId,
        currentPlayerId: currentPlayerId,
      );
      if (!isCurrent()) return false;

      final refreshed = result.fold((_) => null, (game) => game);
      final current = _readState();
      if (refreshed != null) {
        final shown = current is GameLoaded ? current.gameState : null;
        if (current is GameWaitingForRound &&
            refreshed.currentRound.roundNumber < current.roundNumber) {
          return false;
        }
        final merged = shown == null
            ? refreshed
            : _snapshotMerger.mergeResume(
                current: shown,
                before: before is GameLoaded ? before.gameState : null,
                refreshed: refreshed,
              );
        _onLoaded(GameLoaded(merged ?? shown!));
        if (merged != null &&
            (reconnectOnResume ||
                merged.currentRound.id != shown?.currentRound.id)) {
          _subscribe(merged.currentRound.id, roomId: roomId);
        }
        return true;
      }

      final failure = result.fold((value) => value, (_) => null);
      if (failure is OnlineRoundUnavailable) {
        await _onUnavailable(roomId, failure);
        return true;
      }
      _tracker.addBreadcrumb(
        'snapshotRefresh:failure',
        data: {'roomId': roomId, 'attempt': attempt, 'error': failure?.message},
      );
      if (attempt < maxRetries) {
        await _retryScheduler.wait(Duration(seconds: attempt));
      } else if (current is GameLoaded && current.isReconnecting) {
        _onLoaded(GameLoaded(current.gameState));
      } else if (reconnectOnResume &&
          current is! GameLoaded &&
          current is! GameWaitingForRound) {
        _onLoadError(failure?.code ?? AppErrorCode.network);
      }
    }
    return false;
  }
}
