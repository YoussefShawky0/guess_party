import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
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
    required void Function(String roundId, {required String roomId}) subscribe,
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
       _subscribe = subscribe;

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
  final void Function(String roundId, {required String roomId}) _subscribe;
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

      final failure = result.fold<Failure?>((f) => f, (_) => null);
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

  /// Refresh game state when app is resumed.
  /// Keeps current UI state on transient network failures and retries silently.
  Future<void> refreshOnResume({
    required String roomId,
    required String? sessionRoomId,
    required String currentPlayerId,
    required int maxRetries,
  }) async {
    if (_isClosed() ||
        currentPlayerId.isEmpty ||
        roomId != sessionRoomId ||
        maxRetries < 1 ||
        _readState() is GameEnded) {
      return;
    }

    final previousState = _readState();
    final session = _readSession();
    final request = ++_resumeGeneration;
    if (previousState is GameLoaded) {
      _onLoaded(GameLoaded(previousState.gameState, isReconnecting: true));
    }

    _tracker.addBreadcrumb(
      'resumeRefresh:start',
      data: {'roomId': roomId, 'maxRetries': maxRetries},
    );

    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      if (_isClosed() ||
          session != _readSession() ||
          request != _resumeGeneration ||
          _readState() is GameEnded) {
        return;
      }
      final before = _readState();
      final result = await _repository.getGameState(
        roomId: roomId,
        currentPlayerId: currentPlayerId,
      );

      if (_isClosed() ||
          session != _readSession() ||
          request != _resumeGeneration ||
          _readState() is GameEnded) {
        return;
      }

      final succeeded = result.fold((_) => false, (_) => true);
      if (succeeded) {
        final refreshed = result.fold((_) => null, (value) => value);
        if (refreshed != null) {
          final current = _readState();
          var mergedState = refreshed;
          if (current is GameLoaded) {
            final merged = _snapshotMerger.mergeResume(
              current: current.gameState,
              before: before is GameLoaded ? before.gameState : null,
              refreshed: refreshed,
            );
            if (merged == null) {
              _onLoaded(GameLoaded(current.gameState));
              return;
            }
            mergedState = merged;
          }

          _tracker.addBreadcrumb(
            'resumeRefresh:success',
            data: {
              'roomId': roomId,
              'attempt': attempt,
              'roundId': mergedState.currentRound.id,
            },
          );

          _onLoaded(GameLoaded(mergedState, isReconnecting: false));
          _subscribe(mergedState.currentRound.id, roomId: mergedState.roomId);
        }
        return;
      }

      final failure = result.fold((value) => value, (_) => null);
      _tracker.addBreadcrumb(
        'resumeRefresh:failure',
        data: {
          'roomId': roomId,
          'attempt': attempt,
          'error': failure?.message ?? 'unknown error',
        },
      );

      if (attempt < maxRetries) {
        await _retryScheduler.wait(Duration(seconds: attempt));
      } else if (_readState() case final GameLoaded current) {
        _onLoaded(GameLoaded(current.gameState));
      } else {
        // If there is no previously visible game state, show the error.
        _onLoadError(failure?.code ?? AppErrorCode.network);
      }
    }
  }
}
