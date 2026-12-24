import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/round_result_view.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

Widget _view(
  RoundInfo round, {
  Map<String, int>? scores,
  Widget? action,
  VoidCallback? onLeave,
  int playerCount = 4,
}) => onlineRoundApp(
  child: RoundResultView(
    round: round,
    players: onlinePlayers(playerCount),
    playerScores: scores ?? const {'p0': 10, 'p1': 25, 'p2': 15, 'p3': 0},
    totalRounds: 3,
    onLeave: onLeave ?? () {},
    action: action,
  ),
);

Color _stageColor(WidgetTester tester) {
  final box = tester.widget<AnimatedContainer>(
    find.descendant(
      of: find.byType(RoundStage),
      matching: find.byType(AnimatedContainer),
    ),
  );
  return (box.decoration! as BoxDecoration).color!;
}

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

  testWidgets('escaped imposter: red stage, face, name, votes, word', (
    tester,
  ) async {
    await tester.pumpWidget(_view(_escaped));
    expect(_stageColor(tester), AppColors.stageImposter);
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

  testWidgets('caught imposter: green stage and the count out of all votes', (
    tester,
  ) async {
    await tester.pumpWidget(_view(_caught));
    expect(_stageColor(tester), AppColors.stageInnocent);
    expect(find.text('You caught the imposter!'), findsOneWidget);
    expect(find.text('3 votes out of 4'), findsOneWidget);
  });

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
