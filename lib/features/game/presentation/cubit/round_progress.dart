import 'dart:math' show max;

import 'package:guess_party/features/game/domain/entities/game_state.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';

/// Whether [round] is a newer round than the [shown] one.
bool isRoundAhead(RoundInfo round, RoundInfo shown) =>
    round.id != shown.id && round.roundNumber > shown.roundNumber;

/// Compare snapshots of the same round. Some RPC responses have no revision.
bool canApplyRoundUpdate(RoundInfo incoming, RoundInfo current) =>
    incoming.id == current.id &&
    incoming.roomId == current.roomId &&
    incoming.roundNumber == current.roundNumber &&
    incoming.phase.index >= current.phase.index &&
    (incoming.revision == null ||
        current.revision == null ||
        incoming.revision! >= current.revision!);

/// Scores only grow inside a game (`finalize_voting` adds 0/10/20), so the
/// higher value is the newer one; this keeps a players event sent before
/// finalizing from undoing the host's scores. Missing players keep theirs.
Map<String, int> higherScores(
  Map<String, int> current,
  Map<String, int> incoming,
) => {
  ...current,
  for (final entry in incoming.entries)
    entry.key: max(current[entry.key] ?? 0, entry.value),
};

int connectedPlayersForRound({
  required GameState game,
  required String roundId,
}) {
  final currentRound = game.currentRound;
  final roundPlayerIds = currentRound.id == roundId
      ? currentRound.playerIds.toSet()
      : <String>{};

  return game.players
      .where(
        (player) =>
            player.isOnline &&
            (roundPlayerIds.isEmpty || roundPlayerIds.contains(player.id)),
      )
      .length;
}
