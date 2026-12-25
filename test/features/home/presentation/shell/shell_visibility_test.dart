import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/home_shell_harness.dart';
import '../../../../helpers/recording_analytics.dart';
import '../../../../helpers/stats_fakes.dart';
import '../../../friends/views/friends_view_fakes.dart';

class _UserRepository extends FakeHomeRepository {
  _UserRepository() : super(fullUser);

  int loads = 0;

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() async {
    loads++;
    return super.getCurrentUser();
  }
}

class _StatsRepository extends FakeStatsRepository {
  _StatsRepository() : super(statsFailure);

  int loads = 0;

  @override
  Future<Either<Failure, PlayerStats>> getMyStats() async {
    loads++;
    return super.getMyStats();
  }
}

class _Probe extends StatelessWidget {
  const _Probe(this.tab);
  final HomeTab tab;

  @override
  Widget build(BuildContext context) {
    final visible = ShellTab.of(context, tab);
    return Scaffold(
      body: ListView(
        key: Key('probe-${tab.name}'),
        controller: ShellTab.scrollOf(context, tab),
        children: [
          TextButton(
            key: Key('probe-dialog-${tab.name}'),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (_) => const AlertDialog(title: Text('Dialog')),
            ),
            child: Text('${tab.name}:$visible'),
          ),
          for (var i = 0; i < 30; i++)
            SizedBox(height: 48, child: Text('row $i')),
        ],
      ),
    );
  }
}

class _Harness {
  final user = _UserRepository();
  final stats = _StatsRepository();
  final cups = TestCupsRepository();
  final challenges = TestChallengesRepository();
  final invites = FakeFriendInvitesCubit();
  final analytics = RecordingAnalytics();
  final friends = FakeFriendsCubit(
    initial: FriendsState(overview: sampleOverview()),
  );

  int get arenaViews =>
      analytics.events.whereType<ChallengesViewedEvent>().length;

  List<int> get loads => [
    user.loads,
    stats.loads,
    friends.loads,
    challenges.loads,
    cups.loads,
  ];

  Future<GoRouter> pump(WidgetTester tester) async {
    final router = testHomeShell(
      home: HomeCubit(repository: user),
      badges: BadgeSummaryCubit(
        repository: stats,
        store: FakeBadgeSummaryStore(),
        userId: fullUser.id,
      ),
      cups: CupsCubit(repository: cups),
      challenges: ChallengesCubit(repository: challenges, analytics: analytics),
      invites: invites,
      friends: friends,
      ownsCubits: true,
      tabs: const {
        AppRoutes.home: _Probe(HomeTab.play),
        AppRoutes.arena: _Probe(HomeTab.arena),
        AppRoutes.friends: _Probe(HomeTab.crew),
        AppRoutes.profile: _Probe(HomeTab.me),
      },
      pages: [
        GoRoute(
          path: AppRoutes.settings,
          builder: (_, _) => const Scaffold(body: Text('Settings page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(routerApp(router));
    await tester.pumpAndSettle();
    return router;
  }
}

Finder _key(String key, {bool skipOffstage = true}) =>
    find.byKey(Key(key), skipOffstage: skipOffstage);

Future<void> _tap(WidgetTester tester, String key) async {
  await tester.tap(_key(key));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'signal follows selection, root pages and pause, with dialogs visible',
    (tester) async {
      final harness = _Harness();
      final router = await harness.pump(tester);
      Finder signal(String value) => find.text(value, skipOffstage: false);
      expect(signal('play:true'), findsOneWidget);
      await _tap(tester, 'home-tab-arena');
      expect(signal('play:false'), findsOneWidget);
      expect(signal('arena:true'), findsOneWidget);

      await _tap(tester, 'probe-dialog-arena');
      expect(find.text('Dialog'), findsOneWidget);
      expect(signal('arena:true'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(harness.arenaViews, 1);

      unawaited(router.push<void>(AppRoutes.settings));
      await tester.pumpAndSettle();
      expect(signal('arena:false'), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
      expect(signal('arena:true'), findsOneWidget);
      expect(harness.arenaViews, 2);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.scheduleForcedFrame();
      await tester.pump();
      expect(signal('arena:false'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(signal('arena:true'), findsOneWidget);
      expect(harness.arenaViews, 3);
    },
  );

  testWidgets(
    'refresh targets, initial loads, throttle, cover return and resume',
    (tester) async {
      final h = _Harness();
      final router = await h.pump(tester);
      expect(h.loads, [1, 1, 1, 1, 1]);
      expect(h.invites.starts, 1);

      await _tap(tester, 'home-tab-arena');
      expect(h.loads, [1, 1, 1, 2, 2]);
      await _tap(tester, 'home-friends-button');
      expect(h.loads, [1, 1, 2, 2, 2]);
      await _tap(tester, 'home-profile-chip');
      expect(h.loads, [2, 2, 3, 2, 2]);
      await _tap(tester, 'home-tab-play');
      expect(h.loads, [2, 2, 3, 2, 2]);
      expect(h.arenaViews, 1);

      await _tap(tester, 'probe-dialog-play');
      router.pop();
      await tester.pumpAndSettle();
      expect(h.loads, [2, 2, 3, 2, 2]);

      unawaited(router.push<void>(AppRoutes.settings));
      await tester.pumpAndSettle();
      expect(h.loads, [2, 2, 3, 2, 2]);
      router.pop();
      await tester.pumpAndSettle();
      expect(h.loads, [3, 2, 4, 3, 3]);

      Future<void> resume() async {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pumpAndSettle();
      }

      // Coming back to the app reloads, even right after the last load.
      await resume();
      expect(h.loads, [4, 2, 5, 4, 4]);
      expect(h.invites.refreshes, 1);
      await resume();
      expect(h.loads, [5, 2, 6, 5, 5]);
      expect(h.invites.refreshes, 2);
      expect(h.invites.starts, 1);
    },
  );

  testWidgets('tapping the current tab scrolls its preserved page to top', (
    tester,
  ) async {
    await _Harness().pump(tester);
    final list = _key('probe-play');
    await tester.drag(list, const Offset(0, -320));
    await tester.pumpAndSettle();
    final controller = tester.widget<ListView>(list).controller!;
    expect(controller.offset, greaterThan(0));

    await _tap(tester, 'home-tab-arena');
    await _tap(tester, 'home-tab-play');
    expect(controller.offset, greaterThan(0));
    await _tap(tester, 'home-tab-play');
    expect(controller.offset, 0);
  });
}
