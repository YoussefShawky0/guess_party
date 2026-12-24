import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_player.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_ranking.dart';
import 'package:guess_party/features/game/presentation/views/widgets/podium_effects.dart';
import 'package:guess_party/features/game/presentation/views/widgets/podium_widget.dart';
import 'package:guess_party/l10n/l10n.dart';

import '../../../../helpers/game_ui_helpers.dart';

List<Player> _players(int count) => List.generate(
  count,
  (i) => Player(
    id: 'p$i',
    roomId: 'room',
    userId: 'u$i',
    username: 'Player $i اسم اللاعب الطويل',
    score: 0,
    isHost: i == 0,
  ),
);

Map<String, int> _scores(List<Player> players) => {
  for (final (i, player) in players.indexed) player.id: (10 - i) * 10,
};

Finder _painter<T extends CustomPainter>() => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is T,
);

final _crown = find.byWidgetPredicate(
  (widget) =>
      widget is FaIcon &&
      widget.icon == (const FaIcon(FontAwesomeIcons.crown)).icon,
);

void main() {
  setUpAll(loadGameFonts);

  test('competition ranking keeps input order for equal scores', () {
    final players = _players(4);
    final standings = rankGameOverPlayers(players, {
      'p0': 20,
      'p1': 30,
      'p2': 30,
      'p3': 10,
    });
    expect(standings.map((entry) => entry.player.id), ['p1', 'p2', 'p0', 'p3']);
    expect(standings.map((entry) => entry.place), [1, 1, 3, 4]);
    expect(players.map((player) => player.id), ['p0', 'p1', 'p2', 'p3']);
  });

  test('missing scores are zero and rank above negative scores', () {
    final standings = rankGameOverPlayers(_players(4), {'p0': -1, 'p2': -1});
    expect(standings.map((entry) => entry.player.id), ['p1', 'p3', 'p0', 'p2']);
    expect(standings.map((entry) => entry.place), [1, 1, 3, 3]);
    expect(standings.map((entry) => entry.score), [0, 0, -1, -1]);
    expect(rankGameOverPlayers([], {}), isEmpty);
  });

  for (final scores in [
    {'p0': 30, 'p1': 20, 'p2': 10},
    {'p0': 30, 'p1': 30, 'p2': 10},
    {'p0': -3, 'p1': 0, 'p2': 0},
  ]) {
    testWidgets('headline, crowns and rays for ${scores.values}', (
      tester,
    ) async {
      final players = _players(3);
      await tester.pumpWidget(
        gameTestApp(
          home: GameOverView(players: players, playerScores: scores),
          disableAnimations: true,
        ),
      );
      final context = tester.element(find.byType(GameOverView));
      final l10n = context.l10n;
      final winners = scores.values.where((score) => score == 30).length;
      final headline = switch (winners) {
        0 => l10n.gameOverNoWinner,
        1 => l10n.gameOverWinner(isolate(players.first.username)),
        _ => l10n.gameOverTie,
      };
      expect(find.text(headline), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text(headline),
          matching: find.byWidgetPredicate(
            (widget) => widget is Semantics && widget.properties.header == true,
          ),
        ),
        findsOneWidget,
      );
      expect(_crown, findsNWidgets(winners));
      // Nobody scored: everyone is listed, without a podium or places.
      expect(
        find.byType(PodiumWidget),
        winners == 0 ? findsNothing : findsOneWidget,
      );
      expect(find.text('1'), findsNWidgets(winners));
      expect(
        _painter<PodiumRaysPainter>(),
        findsNWidgets(winners == 0 ? 0 : 1),
      );
      expect(_painter<PodiumConfettiPainter>(), findsNothing);
      expect(find.text(l10n.finalLeaderboard), findsNothing);
      for (final widget in tester.widgetList<Opacity>(
        find.ancestor(of: _crown, matching: find.byType(Opacity)),
      )) {
        expect(widget.opacity, 1);
      }
      if (winners == 2) {
        expect(
          tester.getTopLeft(_crown.at(0)).dy,
          tester.getTopLeft(_crown.at(1)).dy,
        );
      }
    });
  }

  for (final online in [true, false]) {
    for (final current in ['u0', 'u3']) {
      testWidgets('You tag for $current with online=$online', (tester) async {
        final players = _players(4);
        await tester.pumpWidget(
          gameTestApp(
            disableAnimations: true,
            home: GameOverView(
              players: players,
              playerScores: _scores(players),
              currentUserId: current,
              gameMode: online
                  ? GameConstants.gameModeOnline
                  : GameConstants.gameModeLocal,
            ),
          ),
        );
        final l10n = tester.element(find.byType(GameOverView)).l10n;
        expect(find.text(l10n.gameOverYou), findsNWidgets(online ? 1 : 0));
        final entry = rankGameOverPlayers(
          players,
          _scores(players),
        ).singleWhere((entry) => entry.player.userId == current);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is Semantics &&
                widget.properties.label ==
                    gameOverPlayerLabel(
                      tester.element(find.byType(GameOverView)),
                      entry,
                      online,
                    ) &&
                widget.excludeSemantics,
          ),
          findsOneWidget,
        );
      });
    }
  }

  for (final count in [2, 3, 4, 10]) {
    for (final locale in [const Locale('ar'), const Locale('en')]) {
      for (final light in [false, true]) {
        testWidgets(
          '$count players, ${locale.languageCode}, light=$light, 320×640 at 1.3',
          (tester) async {
            tester.view.physicalSize = const Size(320, 640);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.reset);
            final players = _players(count);
            await tester.pumpWidget(
              gameTestApp(
                locale: locale,
                textScale: 1.3,
                disableAnimations: true,
                home: Theme(
                  data: light ? AppTheme.lightTheme : AppTheme.darkTheme,
                  child: GameOverView(
                    players: players,
                    playerScores: _scores(players),
                    currentUserId: 'u0',
                  ),
                ),
              ),
            );
            expect(find.byType(GameOverAvatar), findsNWidgets(count));
            expect(tester.takeException(), isNull);
            final home = find.byKey(const Key('game-over-home'));
            await tester.scrollUntilVisible(
              home,
              150,
              scrollable: find.byType(Scrollable),
            );
            await tester.pumpAndSettle();
            expect(home.hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('podium entrance settles and does not restart on rebuild', (
    tester,
  ) async {
    final players = _players(3);
    final standings = rankGameOverPlayers(players, _scores(players));
    Widget app() => gameTestApp(
      home: Scaffold(
        body: PodiumWidget(
          standings: standings,
          currentUserId: null,
          reserveFriendControl: false,
        ),
      ),
    );
    await tester.pumpWidget(app());
    expect(_painter<PodiumConfettiPainter>(), findsOneWidget);
    final crown = _crown;
    final opacity = find.ancestor(of: crown, matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity).opacity, 0);
    await tester.pumpAndSettle(const Duration(milliseconds: 80));
    expect(tester.widget<Opacity>(opacity).opacity, 1);
    await tester.pumpWidget(app());
    expect(tester.widget<Opacity>(opacity).opacity, 1);
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
