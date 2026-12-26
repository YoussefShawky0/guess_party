import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/round_progress.dart';

class GameSnapshotMerger {
  const GameSnapshotMerger();

  GameState? mergeResume({
    required GameState current,
    required GameState? before,
    required GameState refreshed,
  }) {
    final shown = current.currentRound;
    final incoming = refreshed.currentRound;
    final roundChangedDuringRead =
        before != null && before.currentRound != shown;
    final newerRevision = (incoming.revision ?? -1) > (shown.revision ?? -1);
    final sameRoundUpdate =
        canApplyRoundUpdate(incoming, shown) &&
        (!roundChangedDuringRead ||
            newerRevision ||
            incoming.phase != shown.phase);
    if (current.roomId != refreshed.roomId) return null;

    // The round and the roster are judged apart: a stale round keeps
    // the shown one, while the players, scores and streams still
    // recover (they may have stopped after their retries ran out).
    final keepShownRound = !isRoundAhead(incoming, shown) && !sameRoundUpdate;
    final rosterChangedDuringRead =
        before != null && before.players != current.players;
    return refreshed.copyWith(
      currentRound: keepShownRound
          ? shown
          : incoming.id == shown.id
          ? _keepRoundProgress(incoming, shown)
          : incoming,
      players: rosterChangedDuringRead ? current.players : refreshed.players,
      playerScores: higherScores(current.playerScores, refreshed.playerScores),
    );
  }

  GameState? mergeRound(GameState current, RoundInfo incoming) {
    final shown = current.currentRound;
    if (!canApplyRoundUpdate(incoming, shown)) return null;
    return current.copyWith(currentRound: _keepRoundProgress(incoming, shown));
  }

  GameState mergePlayers(GameState current, List<Player> players) {
    return current.copyWith(
      players: players,
      playerScores: higherScores(current.playerScores, {
        for (final player in players) player.id: player.score,
      }),
    );
  }

  RoundInfo _keepRoundProgress(RoundInfo incoming, RoundInfo shown) => incoming
      .copyWith(revision: incoming.revision ?? shown.revision)
      .keepingVotersOf(shown);
}
