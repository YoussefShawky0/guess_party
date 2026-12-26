import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/home_shell_harness.dart';
import '../../../helpers/stats_fakes.dart';
import '../../friends/views/friends_view_fakes.dart';
import '../challenges_test_data.dart';

const _announcement = ChallengeAnnouncement(
  id: 1,
  keys: [ChallengeKey.spotImpostor],
);

Future<GoRouter> _pump(
  WidgetTester tester,
  FakeChallengesCubit challenges,
) async {
  final router = testHomeShell(
    home: HomeCubit(repository: FakeHomeRepository(fullUser)),
    badges: BadgeSummaryCubit(
      repository: FakeStatsRepository(statsFailure),
      store: FakeBadgeSummaryStore(),
      userId: fullUser.id,
    ),
    challenges: challenges,
    ownsCubits: true,
    pages: [
      GoRoute(
        path: AppRoutes.roomWaitingTemplate,
        builder: (_, _) => const Scaffold(body: Text('Room')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(routerApp(router));
  await _settle(tester);
  return router;
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
  // A message that is closed by the frame above still fades out.
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  final message = find.text('Challenge complete!');
  final play = find.byKey(const Key('home-tab-play'));
  final arena = find.byKey(const Key('home-tab-arena'));
  final crew = find.byKey(const Key('home-friends-button'));

  testWidgets('Play announces a new completion once across the tabs', (
    tester,
  ) async {
    final challenges = FakeChallengesCubit(
      initial: ChallengesState(data: sampleChallenges()),
    );
    await _pump(tester, challenges);
    expect(message, findsNothing);

    challenges.setState(
      ChallengesState(data: sampleChallenges(), announcement: _announcement),
    );
    await _settle(tester);
    expect(message, findsOneWidget);

    await tester.tap(arena);
    await _settle(tester);
    expect(message, findsNothing);
    challenges.setState(
      ChallengesState(
        data: sampleChallenges(overrides: {'streak': 5}),
        announcement: _announcement,
      ),
    );
    await _settle(tester);
    expect(message, findsNothing);
    await tester.tap(play);
    await _settle(tester);
    expect(message, findsNothing);
  });

  testWidgets('a completion heard on Crew waits for Arena or Play', (
    tester,
  ) async {
    final challenges = FakeChallengesCubit();
    await _pump(tester, challenges);
    await tester.tap(crew);
    await _settle(tester);

    challenges.setState(const ChallengesState(announcement: _announcement));
    await _settle(tester);
    expect(message, findsNothing);

    await tester.tap(arena);
    await _settle(tester);
    expect(message, findsOneWidget);
    await tester.tap(play);
    await _settle(tester);
    expect(message, findsNothing);
  });

  testWidgets('a covering room never announces or refreshes challenges', (
    tester,
  ) async {
    final challenges = FakeChallengesCubit();
    final router = await _pump(tester, challenges);
    final initialLoads = challenges.loads;
    unawaited(router.push<void>(AppRoutes.roomWaiting('room')));
    await _settle(tester);
    challenges.setState(const ChallengesState(announcement: _announcement));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await _settle(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _settle(tester);
    expect(find.text('Room'), findsOneWidget);
    expect(message, findsNothing);
    expect(challenges.loads, initialLoads);

    router.pop();
    await _settle(tester);
    await _settle(tester);
    expect(message, findsOneWidget);
    expect(challenges.loads, initialLoads + 1);
  });
}
