import 'package:guess_party/features/auth/domain/entities/player.dart';

typedef RankedPlayer = ({Player player, int place, int score});

/// Competition ranking, with incoming order as the tiebreaker for display.
List<RankedPlayer> rankGameOverPlayers(
  List<Player> players,
  Map<String, int> playerScores,
) {
  final ordered =
      [
        for (final (index, player) in players.indexed)
          (index: index, player: player, score: playerScores[player.id] ?? 0),
      ]..sort((a, b) {
        final byScore = b.score.compareTo(a.score);
        return byScore == 0 ? a.index.compareTo(b.index) : byScore;
      });
  var place = 0;
  int? previousScore;
  final standings = <RankedPlayer>[];
  for (final (index, entry) in ordered.indexed) {
    if (previousScore != entry.score) place = index + 1;
    standings.add((player: entry.player, place: place, score: entry.score));
    previousScore = entry.score;
  }
  return standings;
}
