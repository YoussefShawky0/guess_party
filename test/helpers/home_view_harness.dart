import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import '../features/friends/views/friends_view_fakes.dart';
import 'game_ui_helpers.dart';
import 'home_shell_harness.dart';
import 'stats_fakes.dart';

const homeTestConfig = AppConfig(
  environment: AppEnvironment.development,
  distribution: AppDistribution.internal,
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'sb_publishable_test',
  sentryDsn: null,
  sentryTracesSampleRate: 0,
  sentryRelease: null,
  sentryDist: null,
);

class _Cups extends TestCupsRepository {
  _Cups(this.cups);
  final MyCups cups;

  @override
  ResultFuture<MyCups> getMyCups() async => Right(cups);
}

/// Key of the boundary round the whole app, for pictures.
const homeShotKey = Key('home-shot');

/// Pumps the real Home inside the real shell (tab bar included) and settles.
/// Give [invites], [cup] or [challenge] for the "now" strip; none, no strip.
Future<GoRouter> pumpHome(
  WidgetTester tester, {
  Size size = const Size(360, 780),
  Locale locale = const Locale('en'),
  bool light = false,
  double textScale = 1,
  bool reduceMotion = false,
  UserInfo user = fullUser,
  List<FriendRoomInvite> invites = const [],
  CupSummary? cup,
  WeeklyChallenge? challenge,
  double topInset = 24,
  RewardsCubit? rewards,
  SeasonCubit? season,
  List<RouteBase> extraPages = const [],
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = FakeViewPadding(top: topInset, bottom: 16);
  tester.view.viewPadding = FakeViewPadding(top: topInset, bottom: 16);
  addTearDown(tester.view.reset);

  final challenges = TestChallengesRepository();
  if (challenge != null) {
    challenges.data = WeeklyChallenges(
      weekStart: '2026-12-19',
      endsIn: const Duration(days: 2, hours: 3),
      streak: 0,
      earnedCount: 0,
      total: 1,
      challenges: [challenge],
      newlyEarned: const [],
    );
  }
  final router = testHomeShell(
    home: HomeCubit(repository: FakeHomeRepository(user)),
    badges: BadgeSummaryCubit(
      repository: FakeStatsRepository(statsFailure),
      store: FakeBadgeSummaryStore(),
      userId: user.id,
    ),
    invites: invites.isEmpty ? null : FakeFriendInvitesCubit(invites: invites),
    challenges: ChallengesCubit(repository: challenges),
    cups: CupsCubit(
      repository: _Cups(MyCups(running: [?cup], finished: const [])),
    ),
    ownsCubits: true,
    tabs: {
      AppRoutes.home: const HomeView(config: homeTestConfig),
      AppRoutes.profile: const ProfileView(),
    },
    pages: [
      for (final path in [
        AppRoutes.stats,
        AppRoutes.settings,
        AppRoutes.createRoom,
        AppRoutes.joinRoom,
        AppRoutes.cupTemplate,
        AppRoutes.roomWaitingTemplate,
      ])
        GoRoute(
          path: path,
          builder: (_, state) => Scaffold(body: Text(state.uri.path)),
        ),
      ...extraPages,
    ],
  );
  addTearDown(router.dispose);
  Widget app(Widget child) {
    var wrapped = child;
    if (season != null) {
      wrapped = BlocProvider<SeasonCubit>.value(value: season, child: wrapped);
    }
    if (rewards != null) {
      wrapped = BlocProvider<RewardsCubit>.value(
        value: rewards,
        child: wrapped,
      );
    }
    return wrapped;
  }

  await tester.pumpWidget(
    RepaintBoundary(
      key: homeShotKey,
      child: app(
        MaterialApp.router(
          debugShowCheckedModeBanner: false,
          routerConfig: router,
          theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(textScale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
        ),
      ),
    ),
  );
  await settleHome(tester);
  return router;
}

/// Lets the loads and Home's 2 second update check finish, 3.5 seconds in all:
/// the scene's first act comes after 4.
Future<void> settleHome(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 500));
}
