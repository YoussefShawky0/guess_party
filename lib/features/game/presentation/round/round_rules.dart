import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';

/// Points the server gives in `finalize_voting`.
const int correctVotePoints = 10;
const int imposterEscapePoints = 20;

/// Players in speaking order. The starter moves by one seat every round, and
/// never depends on who the imposter is: that would be a clue.
List<Player> speakingOrder(List<Player> players, int roundNumber) {
  if (players.isEmpty) return const [];
  final start = (roundNumber - 1) % players.length;
  return [...players.skip(start), ...players.take(start)];
}

/// Shared-Device: whose turn it is to vote, or null when everyone voted.
/// Read from the recorded votes, so it survives a restart.
Player? currentVoter(List<Player> players, RoundInfo round) => players
    .where((player) => !round.playerVotes.containsKey(player.id))
    .firstOrNull;

/// Points each player won in this round, as the server counts them: a vote
/// for the imposter pays even when the imposter escapes.
Map<String, int> roundGains(List<Player> players, RoundInfo round) {
  final imposterId = round.imposterPlayerId;
  if (imposterId == null) return const {};
  return {
    for (final player in players)
      player.id:
          (round.playerVotes[player.id] == imposterId ? correctVotePoints : 0) +
          (player.id == imposterId && !round.imposterCaught
              ? imposterEscapePoints
              : 0),
  };
}
