import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_player.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_over_ranking.dart';
import 'package:guess_party/features/game/presentation/views/widgets/podium_effects.dart';
import 'package:guess_party/features/game/presentation/views/widgets/podium_widget.dart';
import 'package:guess_party/features/game/presentation/views/widgets/victory_dance/dance_painters.dart';
import 'package:guess_party/features/game/presentation/views/widgets/victory_dance/pyramid_painter.dart';
import 'package:guess_party/features/game/presentation/views/widgets/victory_dance/pyramid_stage.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/victory_move.dart';

import '../../../../helpers/game_ui_helpers.dart';

Player _player(
  String id, {
  String? name,
  VictoryMove move = VictoryMove.none,
  NameColor color = NameColor.none,
  bool online = true,
}) => Player(
  id: id,
  roomId: 'room',
  userId: 'u$id',
  username: name ?? 'Name $id',
  score: 0,
  isHost: id == 'a',
  isOnline: online,
  frameId: FrameId.royal,
  victoryMove: move,
  nameColor: color,
);

const _scores = {'a': 60, 'b': 40, 'c': 10};

Finder _painter<T extends CustomPainter>() => find.byWidgetPredicate(
  (widget) => widget is CustomPaint && widget.painter is T,
);

final _stage = find.byType(PyramidStage);

final _crew = find.byWidgetPredicate(
  (widget) =>
      widget is Image &&
      widget.image is AssetImage &&
      (widget.image as AssetImage).assetName.contains('/crew/'),
);

Widget _app(
  List<Player> players,
  Map<String, int> scores, {
  bool still = false,
  String mode = GameConstants.gameModeOnline,
  double textScale = 1,
  Locale locale = const Locale('en'),
  bool light = false,
}) => gameTestApp(
  locale: locale,
  textScale: textScale,
  disableAnimations: still,
  home: Theme(
    data: light ? AppTheme.lightTheme : AppTheme.darkTheme,
    child: GameOverView(
      players: players,
      playerScores: scores,
      gameMode: mode,
      currentUserId: 'ua',
    ),
  ),
);

List<Player> _crowd({VictoryMove winner = VictoryMove.pyramid, String? name}) =>
    [_player('a', move: winner, name: name), _player('b'), _player('c')];

/// The pictures of the crew have empty margins; compare what is drawn.
Rect _drawn(WidgetTester tester, Element element) {
  final image = element.widget as Image;
  final box = tester.getRect(find.byWidget(image));
  final tall = (image.image as AssetImage).assetName.contains('tall');
  return Rect.fromLTRB(
    box.left + box.width * (tall ? .044 : .11),
    box.top,
    box.right - box.width * (tall ? .226 : .11),
    box.bottom,
  );
}

/// No dancer touches the face (a circle) of any place, the winner's included.
void _expectDancersApart(WidgetTester tester) {
  final dancers = [for (final e in _crew.evaluate()) _drawn(tester, e)];
  expect(dancers, hasLength(2));
  final faces = find
      .byType(GameOverAvatar)
      .evaluate()
      .map((e) => tester.getRect(find.byWidget(e.widget)));
  for (final dancer in dancers) {
    for (final face in faces) {
      final nearest = Offset(
        face.center.dx.clamp(dancer.left, dancer.right),
        face.center.dy.clamp(dancer.top, dancer.bottom),
      );
      expect(
        (nearest - face.center).distance,
        greaterThanOrEqualTo(face.width / 2),
        reason: '$dancer touches $face',
      );
    }
  }
}

void main() {
  setUpAll(loadGameFonts);

  group('the pyramid dance', () {
    testWidgets('takes the first block and shows the approved parts', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(_crowd(name: 'Shawky'), _scores, still: true),
      );
      expect(_stage, findsOneWidget);
      expect(_painter<PyramidPainter>(), findsOneWidget);
      expect(_painter<CrownPainter>(), findsOneWidget);
      expect(_painter<DanceRaysPainter>(), findsOneWidget);
      // The rays of the normal podium and its crown icon give way.
      expect(_painter<PodiumRaysPainter>(), findsNothing);
      expect(find.byIcon(Icons.workspace_premium_rounded), findsNothing);
      // Two of the crew dance beside it.
      expect(find.descendant(of: _stage, matching: _crew), findsNWidgets(2));
      // The name is on the pyramid, the place and the points too.
      for (final text in ['Shawky', '1', '60 points']) {
        expect(
          find.descendant(of: _stage, matching: find.text(text)),
          findsOneWidget,
          reason: text,
        );
      }
      // The other two places keep their blocks.
      expect(find.text('2'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
    });

    testWidgets("the winner's own frame still shows", (tester) async {
      await tester.pumpWidget(_app(_crowd(), _scores, still: true));
      final faces = find.descendant(
        of: _stage,
        matching: find.byType(PlayerAvatar),
      );
      expect(faces, findsOneWidget);
      expect(tester.widget<PlayerAvatar>(faces).frameId, FrameId.royal);
    });

    testWidgets('tied winners: the first who carries it takes the middle', (
      tester,
    ) async {
      final players = [
        _player('a', name: 'Anna'),
        _player('b', name: 'Bilal', move: VictoryMove.pyramid),
        _player('c', name: 'Cairo', move: VictoryMove.pyramid),
      ];
      await tester.pumpWidget(
        _app(players, {'a': 50, 'b': 50, 'c': 50}, still: true),
      );
      expect(
        find.descendant(of: _stage, matching: find.text('Bilal')),
        findsOneWidget,
      );
      for (final name in ['Anna', 'Cairo']) {
        expect(
          find.descendant(of: _stage, matching: find.text(name)),
          findsNothing,
        );
        expect(find.text(name), findsOneWidget);
      }
      // Everybody is still first, with the same points.
      expect(find.text('1'), findsNWidgets(3));
      expect(find.text('50 points'), findsNWidgets(3));
    });

    testWidgets('no dance at zero points', (tester) async {
      await tester.pumpWidget(
        _app(_crowd(), {'a': 0, 'b': 0, 'c': 0}, still: true),
      );
      expect(find.byType(PodiumWidget), findsNothing);
      expect(_stage, findsNothing);
    });

    testWidgets('no dance for a carrier of another place', (tester) async {
      final players = [
        _player('a'),
        _player('b', move: VictoryMove.pyramid),
        _player('c'),
      ];
      await tester.pumpWidget(_app(players, _scores, still: true));
      expect(find.byType(PodiumWidget), findsOneWidget);
      expect(_stage, findsNothing);
      expect(find.byIcon(Icons.workspace_premium_rounded), findsOneWidget);
    });

    testWidgets('a winner without the pyramid gets the normal podium', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(_crowd(winner: VictoryMove.none), _scores, still: true),
      );
      expect(_stage, findsNothing);
      expect(_painter<PodiumRaysPainter>(), findsOneWidget);
    });

    testWidgets('Shared-Device Mode never dances', (tester) async {
      await tester.pumpWidget(
        _app(_crowd(), _scores, still: true, mode: GameConstants.gameModeLocal),
      );
      expect(find.byType(PodiumWidget), findsOneWidget);
      expect(_stage, findsNothing);
    });

    testWidgets('reduced motion shows the still pose at once', (tester) async {
      await tester.pumpWidget(_app(_crowd(), _scores, still: true));
      expect(_stage, findsOneWidget);
      expect(tester.binding.transientCallbackCount, 0);
      expect(_painter<DanceConfettiPainter>(), findsNothing);
      // The crown is in, the face is on the pyramid: no hop, no tilt.
      final crown = find.descendant(of: _stage, matching: find.byType(Opacity));
      for (final opacity in tester.widgetList<Opacity>(crown)) {
        expect(opacity.opacity, 1);
      }
      final rotations = tester.widgetList<Transform>(
        find.descendant(of: _stage, matching: find.byType(Transform)),
      );
      for (final transform in rotations) {
        expect(transform.transform.storage[0], closeTo(1, 1e-9));
      }
    });

    testWidgets('rises first, dances three loops, then rests', (tester) async {
      // The podium alone: the rest of the screen has its own animations.
      Widget podium({bool online = true}) {
        final players = [
          _player('a', move: VictoryMove.pyramid, online: online),
          _player('b'),
          _player('c'),
        ];
        return gameTestApp(
          home: Scaffold(
            body: PodiumWidget(
              standings: rankGameOverPlayers(players, _scores),
              currentUserId: null,
              reserveFriendControl: false,
              dance: true,
            ),
          ),
        );
      }

      await tester.pumpWidget(podium());
      // The podium rises: no dance yet, only the entrance confetti.
      await tester.pump(const Duration(milliseconds: 600));
      final confetti =
          tester.widget<CustomPaint>(_painter<DanceConfettiPainter>()).painter!
              as DanceConfettiPainter;
      expect(confetti.dance.value, 0);
      // The dance runs after the entrance.
      await tester.pump(const Duration(milliseconds: 1000));
      await tester.pump(const Duration(milliseconds: 500));
      expect(confetti.dance.value, inExclusiveRange(0, 1));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      // About 5 seconds later it is over and nothing ticks any more.
      await tester.pump(const Duration(milliseconds: 4600));
      expect(confetti.dance.value, 1);
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.hasRunningAnimations, isFalse);
      // A rebuild with a new presence flag does not start it again.
      await tester.pumpWidget(podium(online: false));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(confetti.dance.value, 1);
    });
    testWidgets('the chip shows a gold name only for a gold name', (
      tester,
    ) async {
      Color? chipColor(String name) => tester
          .widget<Text>(find.descendant(of: _stage, matching: find.text(name)))
          .style
          ?.color;
      await tester.pumpWidget(
        _app(
          [
            _player('a', name: 'Plain', move: VictoryMove.pyramid),
            _player('b'),
            _player('c'),
          ],
          _scores,
          still: true,
        ),
      );
      expect(chipColor('Plain'), Colors.white);
      await tester.pumpWidget(
        _app(
          [
            _player(
              'a',
              name: 'Golden',
              move: VictoryMove.pyramid,
              color: NameColor.gold,
            ),
            _player('b'),
            _player('c'),
          ],
          _scores,
          still: true,
        ),
      );
      expect(chipColor('Golden'), AppColors.rewardGold);
    });

    testWidgets('starts when the players are read again after the rise', (
      tester,
    ) async {
      Widget podium({required bool dance}) {
        final players = [
          _player('a', move: VictoryMove.pyramid),
          _player('b'),
          _player('c'),
        ];
        return gameTestApp(
          home: Scaffold(
            body: PodiumWidget(
              standings: rankGameOverPlayers(players, _scores),
              currentUserId: null,
              reserveFriendControl: false,
              dance: dance,
            ),
          ),
        );
      }

      await tester.pumpWidget(podium(dance: false));
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(podium(dance: true));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pump(const Duration(seconds: 6));
      expect(tester.binding.transientCallbackCount, 0);
    });
    for (final (size, scale) in const [
      (Size(320, 640), 1.0),
      (Size(320, 640), 1.6),
      (Size(390, 844), 1.6),
    ]) {
      for (final locale in [const Locale('ar'), const Locale('en')]) {
        for (final light in [true, false]) {
          testWidgets(
            'long names at $size x$scale, ${locale.languageCode}, light=$light',
            (tester) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);
              const long = 'الاسم الطويل جدا جدا للاعب الفائز Winner Name';
              final players = [
                _player('a', move: VictoryMove.pyramid, name: long),
                _player('b', name: long),
                _player('c', name: long),
              ];
              await tester.pumpWidget(
                _app(
                  players,
                  _scores,
                  still: true,
                  textScale: scale,
                  locale: locale,
                  light: light,
                ),
              );
              expect(_stage, findsOneWidget);
              expect(tester.takeException(), isNull);
              _expectDancersApart(tester);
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

    for (final (name, scores) in const [
      ('a two-way tie', {'a': 60, 'b': 60, 'c': 10}),
      ('a three-way tie', {'a': 60, 'b': 60, 'c': 60}),
    ]) {
      for (final (size, scale) in const [
        (Size(320, 640), 1.0),
        (Size(320, 640), 1.6),
        (Size(390, 844), 1.0),
      ]) {
        testWidgets('$name at $size x$scale keeps the dancers clear', (
          tester,
        ) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            _app(
              _crowd(name: 'شوقي'),
              scores,
              still: true,
              textScale: scale,
              locale: const Locale('ar'),
            ),
          );
          expect(_stage, findsOneWidget);
          expect(tester.takeException(), isNull);
          _expectDancersApart(tester);
        });
      }
    }
    testWidgets('the buttons never wait for the dance', (tester) async {
      await tester.pumpWidget(_app(_crowd(), _scores));
      await tester.pump(const Duration(milliseconds: 100));
      final home = find.byKey(const Key('game-over-home'));
      await tester.scrollUntilVisible(
        home,
        150,
        scrollable: find.byType(Scrollable),
      );
      expect(home.hitTestable(), findsOneWidget);
      expect(tester.binding.transientCallbackCount, greaterThan(0));
    });
  });
}
