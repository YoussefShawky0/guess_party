import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/phase_strip.dart';
import 'package:guess_party/features/game/presentation/round/round_result_view.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/wave_backdrop.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

Widget _view(
  RoundInfo round, {
  Map<String, int>? scores,
  Widget? action,
  VoidCallback? onLeave,
  int playerCount = 4,
  List<Player>? players,
  Locale locale = const Locale('en'),
  double textScale = 1,
}) => onlineRoundApp(
  locale: locale,
  textScale: textScale,
  child: RoundResultView(
    round: round,
    players: players ?? onlinePlayers(playerCount),
    playerScores: scores ?? const {'p0': 10, 'p1': 25, 'p2': 15, 'p3': 0},
    totalRounds: 3,
    onLeave: onLeave ?? () {},
    action: action,
  ),
);

/// [onlinePlayers] where p1, the imposter, has [avatarId].
List<Player> _imposterWith(String avatarId) => [
  for (final p in onlinePlayers(4))
    if (p.id == 'p1')
      Player(
        id: p.id,
        roomId: p.roomId,
        userId: p.userId,
        username: p.username,
        score: p.score,
        isHost: p.isHost,
        avatarId: avatarId,
      )
    else
      p,
];

Color _waveColor(WidgetTester tester) =>
    tester.widget<WaveBackdrop>(find.byType(WaveBackdrop)).color;

// p1 is the imposter. Two of four votes: tied with p2, so they escape.
final _escaped = onlineRound(
  phase: GamePhase.results,
  votes: const {'p0': 'p1', 'p2': 'p1', 'p3': 'p2', 'p1': 'p2'},
);

// Three of four votes: caught.
final _caught = onlineRound(
  phase: GamePhase.results,
  votes: const {'p0': 'p1', 'p2': 'p1', 'p3': 'p1', 'p1': 'p2'},
);

void main() {
  setUpAll(loadGameFonts);

  testWidgets('the result says it is step 4 of 4, also while it loads', (
    tester,
  ) async {
    await tester.pumpWidget(_view(_caught));
    expect(tester.widget<PhaseStrip>(find.byType(PhaseStrip)).step, 4);
    final waiting = _caught.copyWith(imposterPlayerId: null, character: null);
    await tester.pumpWidget(_view(waiting));
    expect(tester.widget<PhaseStrip>(find.byType(PhaseStrip)).step, 4);
  });

  testWidgets('frames show in the ranking; the verdict ring replaces its own', (
    tester,
  ) async {
    final frame = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName.startsWith('assets/frames/'),
    );
    final players = [
      for (final p in onlinePlayers(4))
        Player(
          id: p.id,
          roomId: p.roomId,
          userId: p.userId,
          username: p.username,
          score: p.score,
          isHost: p.isHost,
          frameId: FrameId.laurel,
        ),
    ];
    await tester.pumpWidget(_view(_caught, players: players));

    // One in each of the four ranking rows, none on the imposter's face:
    // the red or green ring is what that face says.
    expect(frame, findsNWidgets(4));
    expect(
      find.descendant(
        of: find.byKey(const Key('result-imposter-ring')),
        matching: frame,
      ),
      findsNothing,
    );
    expect(find.byKey(const Key('result-imposter-ring')), findsOneWidget);
  });

  testWidgets('escaped imposter: moving stage, face, name, votes, word', (
    tester,
  ) async {
    await tester.pumpWidget(_view(_escaped));
    // p1 never picked a face, so the default for their user id shows.
    expect(
      _waveColor(tester),
      AvatarCatalog.backgroundOf(AvatarCatalog.defaultFor('u1')),
    );
    expect(find.text('Round 1 result'), findsOneWidget);
    expect(find.text('The imposter escaped!'), findsOneWidget);
    expect(find.byKey(const Key('result-imposter-face')), findsOneWidget);
    expect(
      tester.getSize(find.byKey(const Key('result-imposter-face'))),
      const Size.square(112),
    );
    expect(find.text('2 votes out of 4'), findsOneWidget);
    expect(find.text('The word was: Cat'), findsOneWidget);
    expect(find.text('After round 1 of 3'), findsOneWidget);
  });

  testWidgets('caught imposter: same stage and the count out of all votes', (
    tester,
  ) async {
    await tester.pumpWidget(_view(_caught));
    final caught = _waveColor(tester);
    await tester.pumpWidget(_view(_escaped));
    expect(_waveColor(tester), caught);
    await tester.pumpWidget(_view(_caught));
    expect(find.text('You caught the imposter!'), findsOneWidget);
    expect(find.text('3 votes out of 4'), findsOneWidget);
    final stage = tester.widget<RoundStage>(find.byType(RoundStage));
    expect(stage.waveColor, isNotNull);
  });

  testWidgets('the stage takes the colour of the imposter avatar', (
    tester,
  ) async {
    final seen = <Color>{};
    for (final id in ['a34', 'a35', 'a30']) {
      await tester.pumpWidget(_view(_escaped, players: _imposterWith(id)));
      expect(_waveColor(tester), AvatarCatalog.backgroundOf(id));
      seen.add(_waveColor(tester));
    }
    expect(seen, hasLength(3));
  });

  testWidgets('the ring is red when caught, green when escaped', (
    tester,
  ) async {
    final ring = find.byKey(const Key('result-imposter-ring'));
    BoxDecoration look() =>
        tester.widget<Container>(ring).decoration! as BoxDecoration;

    await tester.pumpWidget(_view(_caught));
    expect(look().color, AppColors.error);
    // A thin white line, so a red ring still shows on a red wave.
    expect((look().border! as Border).top.color, Colors.white);

    await tester.pumpWidget(_view(_escaped));
    expect(look().color, AppColors.success);
    expect((look().border! as Border).top.color, Colors.white);
    expect(
      tester.widget<Text>(find.text('2 votes out of 4')).style?.color,
      Colors.white,
    );
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('no overflow at 320x640, text 1.3, $locale', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _view(_escaped, locale: Locale(locale), textScale: 1.3),
      );
      await tester.pump(const Duration(seconds: 2));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('each player shows the round gain, only when above zero', (
    tester,
  ) async {
    await tester.pumpWidget(_view(_escaped));
    // p1 escaped (+20); p0 and p2 voted for the imposter (+10 each).
    expect(find.byKey(const Key('gain-p1')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('gain-p1'))).data, '+20');
    expect(tester.widget<Text>(find.byKey(const Key('gain-p0'))).data, '+10');
    expect(tester.widget<Text>(find.byKey(const Key('gain-p2'))).data, '+10');
    expect(find.byKey(const Key('gain-p3')), findsNothing);
  });

  testWidgets('players who got votes show a small count, others none', (
    tester,
  ) async {
    await tester.pumpWidget(_view(_caught));
    expect(
      tester.widget<Text>(find.byKey(const Key('votes-p1'))).data,
      '3 votes',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('votes-p2'))).data,
      '1 vote',
    );
    expect(find.byKey(const Key('votes-p0')), findsNothing);
    expect(find.byKey(const Key('votes-p3')), findsNothing);
  });

  testWidgets('a round without votes shows no vote count line', (tester) async {
    await tester.pumpWidget(_view(onlineRound(phase: GamePhase.results)));
    expect(find.text('The imposter escaped!'), findsOneWidget);
    expect(find.textContaining('out of'), findsNothing);
  });

  testWidgets('equal totals share a rank', (tester) async {
    await tester.pumpWidget(
      _view(_escaped, scores: const {'p0': 10, 'p1': 10, 'p2': 5, 'p3': 0}),
    );
    String place(String id) =>
        tester.widget<Text>(find.byKey(Key('rank-$id'))).data!;
    expect(
      [place('p0'), place('p1'), place('p2'), place('p3')],
      ['1', '1', '3', '4'],
    );
  });

  testWidgets('a missing imposter shows the result without the face', (
    tester,
  ) async {
    final round = onlineRound(
      phase: GamePhase.results,
      imposterId: 'ghost',
      votes: const {'p0': 'ghost', 'p2': 'ghost', 'p3': 'ghost', 'p1': 'p2'},
    );
    await tester.pumpWidget(_view(round));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('result-imposter-face')), findsNothing);
    expect(_waveColor(tester), AppColors.primary);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('You caught the imposter!'), findsOneWidget);
    expect(find.text('3 votes out of 4'), findsOneWidget);
    expect(find.text('The word was: Cat'), findsOneWidget);
  });

  testWidgets('votes for a player who left do not break the ranking', (
    tester,
  ) async {
    final round = onlineRound(
      phase: GamePhase.results,
      votes: const {'p0': 'left', 'p2': 'left', 'p3': 'p1', 'p1': 'left'},
    );
    await tester.pumpWidget(_view(round));
    expect(tester.takeException(), isNull);
    expect(find.byKey(const Key('rank-p0')), findsOneWidget);
  });

  testWidgets('a revealed result with a deleted imposter keeps its action', (
    tester,
  ) async {
    final round = onlineRound(
      phase: GamePhase.results,
      imposterId: null,
    ).copyWith(imposterRevealed: true);
    await tester.pumpWidget(_view(round, action: const Text('Next')));
    expect(find.text('The imposter deleted their account.'), findsOneWidget);
    expect(find.text('The word was: Cat'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.byKey(const Key('result-imposter-face')), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('until the imposter and the word are known it shows progress', (
    tester,
  ) async {
    // Rule 8.
    var left = 0;
    for (final round in [
      onlineRound(phase: GamePhase.results, imposterId: null),
      onlineRound(phase: GamePhase.results, character: null),
    ]) {
      await tester.pumpWidget(_view(round, onLeave: () => left++));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.byKey(const Key('rank-p0')), findsNothing);
      expect(find.textContaining('imposter'), findsNothing);
    }
    await tester.tap(find.byKey(const Key('round-leave')));
    expect(left, 1);
  });

  testWidgets('the action given by the mode is shown under the result', (
    tester,
  ) async {
    await tester.pumpWidget(
      _view(_caught, action: const Text('mode action', key: Key('act'))),
    );
    expect(find.byKey(const Key('act')), findsOneWidget);
    await tester.pumpWidget(_view(_caught));
    expect(find.byKey(const Key('act')), findsNothing);
  });
}
