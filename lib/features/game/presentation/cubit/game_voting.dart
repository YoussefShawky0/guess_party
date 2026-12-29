import 'dart:async';

import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/domain/usecases/submit_vote.dart';
import 'package:guess_party/features/game/presentation/cubit/game_state.dart';
import 'package:guess_party/features/game/presentation/cubit/game_retry_scheduler.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';
import 'package:guess_party/features/game/presentation/cubit/round_progress.dart';

/// Submits and finalizes votes, including confirmation when Realtime is silent.
class GameVoting {
  GameVoting(
    this._repository, {
    required GameTracker tracker,
    required GameRetryScheduler retryScheduler,
    required List<Duration> retryDelays,
    required GameState Function() readState,
    required int Function() readSession,
    required bool Function() isClosed,
    required bool Function() isClosing,
    required void Function(GameLoaded) onLoaded,
    required void Function(GameLoaded, AppErrorCode) onInlineFailure,
    required void Function(AppErrorCode) onActionFailure,
    required void Function() onVoteAccepted,
  }) : _tracker = tracker,
       _retryScheduler = retryScheduler,
       _loadRetryDelays = retryDelays,
       _readState = readState,
       _readSession = readSession,
       _isClosed = isClosed,
       _isClosing = isClosing,
       _onLoaded = onLoaded,
       _onInlineFailure = onInlineFailure,
       _onActionFailure = onActionFailure,
       _onVoteAccepted = onVoteAccepted;

  final GameRepository _repository;
  final GameTracker _tracker;
  final GameRetryScheduler _retryScheduler;
  final List<Duration> _loadRetryDelays;
  final GameState Function() _readState;
  final int Function() _readSession;
  final bool Function() _isClosed;
  final bool Function() _isClosing;
  final void Function(GameLoaded) _onLoaded;
  final void Function(GameLoaded, AppErrorCode) _onInlineFailure;
  final void Function(AppErrorCode) _onActionFailure;
  final void Function() _onVoteAccepted;
  late final _submitVote = SubmitVote(_repository);
  final _submittingVotes = <(String, String)>{};
  final _finalizingRoundIds = <String>{};

  // Submit a vote for a player
  Future<bool> sendVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async {
    if (_isClosed()) return false;
    if (voterId == votedPlayerId) {
      _tracker.addBreadcrumb(
        'sendVote:blockedSelfVote',
        data: {'roundId': roundId, 'voterId': voterId},
      );
      final currentState = _readState();
      if (currentState is GameLoaded) {
        _onInlineFailure(currentState, AppErrorCode.selfVote);
      }
      return false;
    }

    _tracker.addBreadcrumb(
      'sendVote:start',
      data: {'roundId': roundId, 'voterId': voterId},
    );

    final key = (roundId, voterId);
    if (!_submittingVotes.add(key)) return false;
    final session = _readSession();
    final result = await _submitVote(
      roundId: roundId,
      voterId: voterId,
      votedPlayerId: votedPlayerId,
    ).whenComplete(() => _submittingVotes.remove(key));

    if (_isClosed() || session != _readSession()) return result.isRight();
    final current = _readState();
    if (current is GameLoaded && current.gameState.currentRound.id != roundId) {
      return result.isRight();
    }
    return result.fold(
      (failure) {
        if (failure.code == AppErrorCode.selfVote) {
          _tracker.addBreadcrumb(
            'sendVote:selfVoteValidation',
            data: {'roundId': roundId, 'voterId': voterId},
          );
          final latestState = _readState();
          if (latestState is GameLoaded) {
            _onInlineFailure(latestState, AppErrorCode.selfVote);
          }
          return false;
        }

        _tracker.addBreadcrumb(
          'sendVote:failure',
          data: {
            'roundId': roundId,
            'voterId': voterId,
            'error': failure.message,
          },
        );
        _onActionFailure(failure.code);
        return false;
      },
      (_) {
        unawaited(_confirmVote(roundId, voterId));
        _onVoteAccepted();
        return true;
      },
    );
  }

  Future<bool> finalizeVoting(String roundId, String reason) async {
    if (_isClosed() || !_finalizingRoundIds.add(roundId)) return false;
    final session = _readSession();
    _tracker.addBreadcrumb(
      'finalizeVoting:start',
      data: {'roundId': roundId, 'reason': reason},
    );

    try {
      final result = await _repository.finalizeVoting(
        roundId: roundId,
        reason: reason,
      );
      final current = _readState();
      if (_isClosed() ||
          session != _readSession() ||
          current is! GameLoaded ||
          current.gameState.currentRound.id != roundId) {
        return result.isRight();
      }

      return result.fold(
        (failure) {
          _tracker.addBreadcrumb(
            'finalizeVoting:failure',
            data: {'roundId': roundId, 'error': failure.message},
          );
          _onInlineFailure(current, failure.code);
          return false;
        },
        (finalized) {
          if (finalized.roundId != roundId) return false;
          _onLoaded(
            GameLoaded(
              current.gameState.copyWith(
                playerScores: higherScores(
                  current.gameState.playerScores,
                  finalized.scores,
                ),
              ),
              isReconnecting: current.isReconnecting,
            ),
          );
          return true;
        },
      );
    } finally {
      _finalizingRoundIds.remove(roundId);
    }
  }

  /// Realtime may drop the event showing an accepted vote, which would leave
  /// the voter waiting; read the round once (twice on failure) to confirm it.
  Future<void> _confirmVote(String roundId, String voterId) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      if (attempt > 0) {
        await _retryScheduler.wait(
          _loadRetryDelays.isEmpty ? Duration.zero : _loadRetryDelays.first,
        );
      }
      final before = _awaitingVote(roundId, voterId);
      if (before == null) return;

      final result = await _repository.getCurrentRound(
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
      _onLoaded(
        GameLoaded(
          current.gameState.copyWith(
            currentRound: round.copyWith(
              playerVotes: {...round.playerVotes, voterId: vote},
              submittedVoteCount: fetched.submittedVoteCount,
              requiredVoteCount: fetched.requiredVoteCount,
              voterIds: fetched.keepingVotersOf(round).voterIds,
            ),
          ),
          isReconnecting: current.isReconnecting,
        ),
      );
      return;
    }
    _tracker.addBreadcrumb('confirmVote:gaveUp', data: {'roundId': roundId});
  }

  /// The loaded state while it still waits for [voterId]'s vote in [roundId].
  GameLoaded? _awaitingVote(String roundId, String voterId) {
    final current = _readState();
    if (_isClosing() || _isClosed() || current is! GameLoaded) return null;
    final round = current.gameState.currentRound;
    if (round.id != roundId ||
        round.phase != GamePhase.voting ||
        round.getPlayerVote(voterId) != null) {
      return null;
    }
    return current;
  }
}
