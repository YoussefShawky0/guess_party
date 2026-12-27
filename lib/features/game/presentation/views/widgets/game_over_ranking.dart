import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/shared/design/victory_move.dart';

typedef RankedPlayer = ({Player player, int place, int score});

/// The same standings, with the first of the tied winners who carries the
/// pyramid in front, so the dance takes the middle of the podium. Places and
/// scores stay as they are. Nobody dances when nobody scored.
List<RankedPlayer> dancingWinnerFirst(List<RankedPlayer> standings) {
  final winners = standings.takeWhile((entry) => entry.place == 1).toList();
  final dancer = winners.indexWhere(
    (entry) =>
        entry.score > 0 && entry.player.victoryMove == VictoryMove.pyramid,
  );
  if (dancer <= 0) return standings;
  return [winners[dancer], ...standings]..removeAt(dancer + 1);
}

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
