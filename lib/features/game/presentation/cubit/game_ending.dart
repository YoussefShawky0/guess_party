import 'package:dartz/dartz.dart' show Left;
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_state.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';

/// Shares one completion between a host finish and the room's finished event.
class GameEnding {
  GameEnding(
    this._repository, {
    required GameTracker tracker,
    required Duration finalScoresTimeout,
    required GameState Function() readState,
    required int Function() readSession,
    required bool Function() isClosed,
    required void Function(GameEnded) onEnded,
    required void Function(AppErrorCode) onActionFailure,
  }) : _tracker = tracker,
       _finalScoresTimeout = finalScoresTimeout,
       _readState = readState,
       _readSession = readSession,
       _isClosed = isClosed,
       _onEnded = onEnded,
       _onActionFailure = onActionFailure;

  final GameRepository _repository;
  final GameTracker _tracker;
  final Duration _finalScoresTimeout;
  final GameState Function() _readState;
  final int Function() _readSession;
  final bool Function() _isClosed;
  final void Function(GameEnded) _onEnded;
  final void Function(AppErrorCode) _onActionFailure;

  Future<void>? _ending;
  int _endingSession = -1;

  /// Ends the game (host only). True once Game Over has been emitted; false
  /// when the server refused, which keeps the game open with a message.
  Future<bool> finishGame(String roomId) async {
    if (_isClosed()) return false;
    _tracker.addBreadcrumb('finishGame:start', data: {'roomId': roomId});

    final result = await _repository.finishGame(roomId: roomId);

    if (_isClosed()) return false;
    final failure = result.fold((failure) => failure, (_) => null);
    if (failure != null) {
      _tracker.addBreadcrumb(
        'finishGame:failure',
        data: {'roomId': roomId, 'error': failure.message},
      );
      _onActionFailure(failure.code);
      return false;
    }
    await complete(roomId);
    return true;
  }

  /// The one way a game ends, for the host's finish and for the room's
  /// 'finished' event alike, so Game Over appears once. The server may have
  /// changed scores while finishing (a Shared-Device game stopped during
  /// voting), so it reads them; on failure or after [_finalScoresTimeout] it
  /// keeps what the screen shows.
  Future<void> complete(String roomId, {List<Player>? snapshotPlayers}) {
    final pending = _ending;
    final session = _readSession();
    if (pending != null && _endingSession == session) {
      return pending;
    }
    _endingSession = session;
    return _ending = _endWithServerScores(roomId, session, snapshotPlayers);
  }

  Future<void> _endWithServerScores(
    String roomId,
    int session,
    List<Player>? snapshotPlayers,
  ) async {
    final before = _readState();
    if (before is GameLoaded) _tracker.gameFinished(before.gameState);

    final read = await _repository
        .getRoomPlayers(roomId: roomId)
        .timeout(
          _finalScoresTimeout,
          onTimeout: () => const Left(
            ServerFailure('final scores timed out', code: AppErrorCode.network),
          ),
        );
    if (_isClosed() || session != _readSession()) return;

    final players = read.fold((_) => null, (players) => players);
    if (players != null && players.isNotEmpty) {
      _onEnded(
        GameEnded(
          players: players,
          playerScores: {for (final player in players) player.id: player.score},
        ),
      );
      return;
    }
    final current = _readState();
    final shown = current is GameLoaded
        ? current.gameState
        : before is GameLoaded
        ? before.gameState
        : null;
    final fallbackPlayers =
        shown?.players ??
        snapshotPlayers ??
        (current is GameWaitingForRound ? current.players : const <Player>[]);
    _onEnded(
      GameEnded(
        players: fallbackPlayers,
        playerScores:
            shown?.playerScores ??
            {for (final player in fallbackPlayers) player.id: player.score},
      ),
    );
  }
}
