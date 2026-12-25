import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_header.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_ranking.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();
  List<RankedPlayer> rank(List<int> scores) {
    final players = [
      for (final (i, _) in scores.indexed)
        Player(
          id: 'p$i',
          roomId: 'r',
          userId: 'u$i',
          username: 'P$i',
          score: 0,
          isHost: i == 0,
        ),
    ];
    return rankGameOverPlayers(players, {
      for (final (i, s) in scores.indexed) 'p$i': s,
    });
  }

  String headline(List<int> scores) {
    final standings = rank(scores);
    final hasWinner = standings.isNotEmpty && standings.first.score > 0;
    return gameOverHeadline(l10n, standings, hasWinner: hasWinner);
  }

  test('one leader is named', () {
    expect(headline([30, 20]), l10n.gameOverWinner(isolate('P0')));
  });

  test('a shared first place is a tie', () {
    expect(headline([30, 30, 10]), l10n.gameOverTie);
  });

  test('nobody scoring, or nobody playing, is no winner', () {
    expect(headline([0, 0]), l10n.gameOverNoWinner);
    expect(headline([]), l10n.gameOverNoWinner);
  });
}
