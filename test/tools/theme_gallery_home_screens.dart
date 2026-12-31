import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/arena/presentation/views/arena_view.dart';
import 'package:guess_party/features/auth/presentation/views/account_upgrade_view.dart';
import 'package:guess_party/features/auth/presentation/views/login_view.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/auth_onboarding_content.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/cup_view.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/home/presentation/views/settings_view.dart';
import 'package:guess_party/features/report/presentation/widgets/player_actions_sheet.dart';
import 'package:guess_party/features/rewards/presentation/views/frames_view.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/domain/entities/player_stats.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/features/stats/presentation/views/stats_view.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/store_view.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_sheet.dart';
import 'package:guess_party/features/terms/presentation/views/rules_view.dart';
import 'package:guess_party/features/terms/presentation/views/terms_view.dart';
import 'package:guess_party/core/data/stored_usage_consent_service.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../features/auth/presentation/views/auth_test_harness.dart';
import '../features/challenges/challenges_test_data.dart';
import '../features/cups/cups_test_data.dart';
import '../features/friends/views/friends_view_fakes.dart';
import '../features/home/presentation/views/settings_test_fixtures.dart';
import '../features/store/fake_avatar_trial_service.dart';
import '../features/store/fake_store_service.dart';
import '../helpers/game_ui_helpers.dart';
import '../helpers/home_shell_harness.dart';
import '../helpers/recording_analytics.dart';
import '../helpers/report_fakes.dart';
import '../helpers/rewards_fakes.dart';
import '../helpers/stats_fakes.dart';
import '../helpers/terms_fakes.dart';
import 'theme_gallery_support.dart';

const _summary = BadgeSummary(
  unlocked: 3,
  total: 9,
  gamesPlayed: 12,
  gamesWon: 5,
);

const _veteran = PlayerStats(
  gamesPlayed: 12,
  gamesWon: 4,
  roundsPlayed: 40,
  roundsAsImposter: 9,
  imposterEscapes: 3,
  correctVotes: 15,
);

const _me = UserInfo(
  id: 'u1',
  username: 'شوقي',
  isAnonymous: false,
  email: 'sam@example.com',
  isLegacyAccount: false,
  avatarId: 'a07',
);

/// A routed app: the page at `/`, theme and texts as the real app has them.
Widget galleryRouted(bool light, GoRouter router) =>
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp.router(
        routerConfig: router,
        theme: galleryTheme(light),
        locale: galleryLocale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );

Future<void> galleryPage(WidgetTester tester, bool light, Widget page) async {
  galleryView(tester);
  final router = GoRouter(
    routes: [
      GoRoute(path: '/', builder: (_, _) => page),
      for (final path in [AppRoutes.accountUpgrade, AppRoutes.rules])
        GoRoute(path: path, builder: (_, _) => const Scaffold()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(galleryRouted(light, router));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

/// A tab inside the real shell, tab bar included.
Future<void> galleryTab(
  WidgetTester tester,
  bool light,
  String route,
  Widget tab, {
  FriendsCubit? friends,
  ChallengesCubit? challenges,
  CupsCubit? cups,
  UserInfo me = _me,
  BadgeSummary summary = _summary,
}) async {
  galleryView(tester);
  final home = HomeCubit(repository: FakeHomeRepository(me));
  final badges = BadgeSummaryCubit(
    repository: FakeStatsRepository(statsFailure),
    store: FakeBadgeSummaryStore(initial: {me.id: summary}),
    userId: me.id,
  );
  addTearDown(home.close);
  addTearDown(badges.close);
  await home.loadUserInfo();
  await badges.load();
  final router = testHomeShell(
    initialLocation: route,
    home: home,
    badges: badges,
    friends: friends,
    challenges: challenges,
    cups: cups,
    tabs: {route: tab},
    pages: [
      for (final path in [AppRoutes.accountUpgrade, AppRoutes.frames])
        GoRoute(path: path, builder: (_, _) => const Scaffold()),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(galleryRouted(light, router));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 500));
}

Future<void> _profile(WidgetTester tester, bool light) => galleryTab(
  tester,
  light,
  AppRoutes.profile,
  ProfileView(
    storeService: FakeStoreService(availableSnapshot()),
    trialService: FakeAvatarTrialService(),
    analytics: RecordingAnalytics(),
  ),
  friends: FakeFriendsCubit(initial: FriendsState(overview: sampleOverview())),
);

Future<void> _arena(WidgetTester tester, bool light) {
  final cups = CupsCubit(
    repository: FakeCupsRepository()..myCups.answer = Right(sampleMyCups()),
    analytics: RecordingAnalytics(),
  );
  addTearDown(cups.close);
  final challenges = FakeChallengesCubit(
    initial: ChallengesState(data: sampleChallenges()),
  );
  addTearDown(challenges.close);
  return galleryTab(
    tester,
    light,
    AppRoutes.arena,
    const ArenaView(),
    cups: cups,
    challenges: challenges,
  );
}

Future<void> _friends(WidgetTester tester, bool light) {
  final cubit = FakeFriendsCubit(
    initial: FriendsState(overview: sampleOverview()),
  );
  addTearDown(cubit.close);
  return galleryTab(
    tester,
    light,
    AppRoutes.friends,
    const FriendsView(),
    friends: cubit,
  );
}

Future<void> _stats(WidgetTester tester, bool light) {
  final cubit = PlayerStatsCubit(
    repository: FakeStatsRepository(const Right(_veteran)),
    seenBadgesStore: FakeSeenBadgesStore(),
  );
  addTearDown(cubit.close);
  return galleryPage(
    tester,
    light,
    BlocProvider.value(
      value: cubit..load(),
      child: StatsView(
        isGuest: false,
        startAtBadges: true,
        player: const StatsPlayer(name: 'شوقي', id: 'u1', avatarId: 'a07'),
      ),
    ),
  );
}

Future<void> _settings(WidgetTester tester, bool light) async {
  mockSettingsPlatform();
  final theme = ThemeCubit();
  final locale = LocaleCubit();
  addTearDown(theme.close);
  addTearDown(locale.close);
  await galleryPage(
    tester,
    light,
    SettingsView(
      themeCubit: theme,
      localeCubit: locale,
      config: settingsInternalConfig,
      homeRepository: FakeHomeRepository(fullUser),
    ),
  );
}

Future<void> _frames(WidgetTester tester, bool light) async {
  final rewards = await loadedRewards(
    FakeRewardsRepository.answering(
      rewardsSnapshot(frame: FrameId.laurel, laurel: true),
    ),
  );
  addTearDown(() => tester.runAsync(rewards.close));
  await galleryPage(
    tester,
    light,
    BlocProvider.value(
      value: rewards,
      child: const FramesView(userId: 'u1', name: 'شوقي', avatarId: 'a07'),
    ),
  );
}

Future<void> _store(WidgetTester tester, bool light) {
  final cubit = StoreCubit(
    service: FakeStoreService(availableSnapshot()),
    analytics: const NoopAnalyticsService(),
  );
  addTearDown(cubit.close);
  return galleryPage(
    tester,
    light,
    BlocProvider.value(value: cubit, child: const StoreView()),
  );
}

/// A page with one button; the tap opens [open] over it.
Future<void> _sheet(
  WidgetTester tester,
  bool light,
  Future<void> Function(BuildContext context) open, {
  bool settle = false,
}) async {
  galleryView(tester);
  await tester.pumpWidget(
    galleryApp(
      light,
      Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => open(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  // A sheet with an endless animation never settles.
  await (settle
      ? tester.pumpAndSettle()
      : tester.pump(const Duration(milliseconds: 800)));
}

Future<void> _cup(WidgetTester tester, bool light) {
  final cubit = CupCubit(
    repository: FakeCupsRepository()..cup.answer = Right(sampleCup()),
    cupId: 'cup-1',
    analytics: RecordingAnalytics(),
  );
  addTearDown(cubit.close);
  cubit.load();
  return galleryPage(
    tester,
    light,
    BlocProvider.value(
      value: cubit,
      child: CupView(share: (_) {}),
    ),
  );
}

class _SignedIn extends Fake implements AuthSessionService {
  @override
  final String currentUserId = 'u1';

  @override
  final bool isAnonymous = false;
}

Future<void> _terms(WidgetTester tester, bool light) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await galleryPage(
    tester,
    light,
    TermsView(
      terms: FakeTermsService(TermsStatus.needed),
      usageConsent: StoredUsageConsentService(prefs),
      session: _SignedIn(),
      homeRepository: FakeHomeRepository(fullUser),
    ),
  );
}

Future<void> _auth(WidgetTester tester, bool light, Widget page) {
  galleryView(tester);
  return pumpAuthPage(
    tester,
    page: page,
    cubit: FakeAuthCubit(),
    locale: galleryLocale,
    dark: !light,
    size: galleryPhone,
  );
}

class _GuestSession extends Fake implements AuthSessionService {
  @override
  bool needsPassword = false;

  @override
  bool isAnonymous = true;

  @override
  String? get currentEmail => null;

  @override
  String get currentUsername => 'Sam';

  @override
  String? get currentUserId => 'u1';

  @override
  bool get isLegacyAccount => false;

  @override
  bool get isEmailVerified => false;

  @override
  bool get hasPasswordRecoverySession => false;

  @override
  Stream<String?> get userIdChanges => const Stream.empty();

  @override
  Stream<AuthLifecycleEvent> get lifecycleEvents => const Stream.empty();
}

Future<void> _report(
  WidgetTester tester,
  bool light, {
  bool reasons = false,
}) async {
  await _sheet(
    tester,
    light,
    (context) => showPlayerActionsSheet(
      context,
      target: (playerId: 'p3', name: 'كريم', avatarId: 'a28'),
      repository: FakeReportRepository(),
      onMute: () async => null,
      onBlocked: () {},
    ),
    settle: true,
  );
  if (reasons) {
    await tester.tap(find.text('إرسال بلاغ'));
    await tester.pumpAndSettle();
  }
}

void addHomeScreens() {
  galleryShot('13-profile', _profile);
  galleryShot('14-stats-badges', _stats);
  galleryShot('15-settings', _settings);
  galleryShot('16-frames', _frames);
  galleryShot('17-store', _store);
  galleryShot(
    '18-avatar-picker',
    (t, l) => _sheet(
      t,
      l,
      (context) => showAvatarPicker(
        context,
        selectedId: 'a07',
        canUse: AvatarCatalog.isFree,
        storeAvailable: true,
        trialId: null,
      ),
    ),
  );
  galleryShot(
    '19-locked-avatar-sheet',
    (t, l) => _sheet(
      t,
      l,
      (context) => showLockedAvatarSheet(
        context,
        avatarId: 'a25',
        storeService: FakeStoreService(availableSnapshot()),
        analytics: const NoopAnalyticsService(),
        trialService: FakeAvatarTrialService(),
      ),
    ),
  );
  galleryShot('20-arena', _arena);
  galleryShot('21-cup', _cup);
  galleryShot('22-crew-friends', _friends);
  galleryShot('23-terms', _terms);
  galleryShot('24-full-rules', (t, l) => galleryPage(t, l, const RulesView()));
  galleryShot('25-name-entry', (t, l) {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    return _auth(
      t,
      l,
      Scaffold(
        body: AuthOnboardingContent(
          formKey: GlobalKey<FormState>(),
          usernameController: controller,
          isLoading: false,
          sessionEnded: false,
          onStartPlaying: () {},
          onLogin: () {},
        ),
      ),
    );
  });
  galleryShot('26-login', (t, l) => _auth(t, l, const LoginView()));
  galleryShot(
    '27-secure-account',
    (t, l) => _auth(t, l, AccountUpgradeView(session: _GuestSession())),
  );
  galleryShot('28-report-sheet-1-actions', _report);
  galleryShot(
    '28-report-sheet-2-reasons',
    (t, l) => _report(t, l, reasons: true),
  );
}
