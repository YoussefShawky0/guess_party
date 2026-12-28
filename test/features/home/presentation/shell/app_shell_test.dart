import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_navigation_coordinator.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/arena/presentation/views/arena_view.dart';
import 'package:guess_party/features/auth/domain/repositories/auth_repository.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/views/auth_view.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';

import '../../../../helpers/app_version_fakes.dart';
import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/home_shell_harness.dart';
import '../../../../helpers/stats_fakes.dart';
import '../../../../helpers/terms_fakes.dart';
import '../../../friends/cubit/friends_fakes.dart' show FakeFriendsRepository;
import '../../../friends/views/friends_view_fakes.dart';

const _config = AppConfig(
  environment: AppEnvironment.development,
  distribution: AppDistribution.internal,
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'sb_publishable_test',
  sentryDsn: null,
  sentryTracesSampleRate: 0,
  sentryRelease: null,
  sentryDist: null,
);

class _Session extends Fake implements AuthSessionService {
  UserInfo? user = guestUser;
  final events = StreamController<AuthLifecycleEvent>.broadcast();

  @override
  String? get currentUserId => user?.id;

  @override
  bool get isAnonymous => user?.isAnonymous ?? false;

  @override
  Stream<AuthLifecycleEvent> get lifecycleEvents => events.stream;
}

class _AuthRepository extends Fake implements AuthRepository {}

class _FriendsRepository extends FakeFriendsRepository {
  @override
  ResultFuture<FriendsOverview> getOverview() async => Right(sampleOverview());

  @override
  ResultFuture<List<FriendRoomInvite>> getMyRoomInvites() async =>
      const Right([]);
}

class _AppHarness {
  final session = _Session();
  final friends = _FriendsRepository();
  final cubits = <BlocBase<Object?>>[];

  T _record<T extends BlocBase<Object?>>(T cubit) {
    cubits.add(cubit);
    return cubit;
  }

  Future<GoRouter> pump(WidgetTester tester, String route) async {
    addTearDown(sl.reset);
    addTearDown(session.events.close);
    sl.registerSingleton<AuthSessionService>(session);
    sl.registerSingleton<AppConfig>(_config);
    sl.registerSingleton<StoreService>(const DisabledStoreService());
    sl.registerFactory(() => AuthCubit(repository: _AuthRepository()));
    sl.registerFactory(
      () => _record(HomeCubit(repository: FakeHomeRepository(session.user!))),
    );
    sl.registerFactoryParam<BadgeSummaryCubit, String, void>(
      (id, _) => _record(
        BadgeSummaryCubit(
          repository: FakeStatsRepository(statsFailure),
          store: FakeBadgeSummaryStore(
            initial: {
              guestUser.id: const BadgeSummary(
                unlocked: 2,
                total: 6,
                gamesPlayed: 5,
              ),
            },
          ),
          userId: id,
        ),
      ),
    );
    sl.registerFactory(() => _record(FriendsCubit(repository: friends)));
    sl.registerFactoryParam<FriendInvitesCubit, String, void>(
      (id, _) => _record(FriendInvitesCubit(repository: friends, userId: id)),
    );
    sl.registerFactory(
      () => _record(ChallengesCubit(repository: TestChallengesRepository())),
    );
    sl.registerFactory(
      () => _record(CupsCubit(repository: TestCupsRepository())),
    );

    tester.binding.platformDispatcher.defaultRouteNameTestValue = route;
    addTearDown(
      tester.binding.platformDispatcher.clearDefaultRouteNameTestValue,
    );
    final router = AppRouter.create(
      terms: FakeTermsService(TermsStatus.accepted),
      version: FakeAppVersionService(),
    );
    addTearDown(router.dispose);
    final auth = AuthNavigationCoordinator(
      sessionService: session,
      onSignedOut: () => router.go(AppRoutes.auth),
      onIntentionalSignedOut: () => router.go(AppRoutes.auth),
      onPasswordRecovery: () => router.go(AppRoutes.resetPassword),
    )..start();
    addTearDown(auth.close);
    await tester.pumpWidget(routerApp(router));
    await _settle(tester);
    return router;
  }
}

Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
  await tester.pump(const Duration(milliseconds: 500));
}

void main() {
  final tabs = [
    (AppRoutes.home, HomeView, 'home-tab-play'),
    (AppRoutes.arena, ArenaView, 'home-tab-arena'),
    (AppRoutes.friends, FriendsView, 'home-friends-button'),
    (AppRoutes.profile, ProfileView, 'home-profile-chip'),
  ];
  Finder key(String value) => find.byKey(Key(value));

  for (final (path, page, tabKey) in tabs) {
    testWidgets('cold start deep link $path selects the right tab', (
      tester,
    ) async {
      final app = _AppHarness();
      final router = await app.pump(tester, path);
      expect(router.routeInformationProvider.value.uri.path, path);
      expect(find.byType(page), findsOneWidget);
      expect(tester.widget<Semantics>(key(tabKey)).properties.selected, isTrue);
      expect(find.byType(BackButton), findsNothing);
      expect(app.friends.activeSubscriptions, 1);
    });
  }

  testWidgets('shared cubits survive tab switches and back returns to Play', (
    tester,
  ) async {
    final app = _AppHarness();
    final router = await app.pump(tester, AppRoutes.home);
    final semantics = tester.ensureSemantics();
    final initial = [...app.cubits];
    expect(initial, hasLength(6));
    expect(
      tester.getSemantics(key('home-tab-play')).getSemanticsData().label,
      contains('Tab 1 of 4'),
    );
    expect(
      tester.getSemantics(key('home-friends-button')).getSemanticsData().label,
      contains('Friends, 1 waiting for you'),
    );
    final badge = tester.widget<Badge>(key('home-friends-badge'));
    expect(badge.isLabelVisible, isTrue);
    semantics.dispose();
    expect((badge.label as Text).data, '1');
    expect(key('player-avatar-dot'), findsOneWidget);

    for (final (path, page, tabKey) in tabs.skip(1)) {
      await tester.tap(key(tabKey));
      await _settle(tester);
      expect(router.routeInformationProvider.value.uri.path, path);
      expect(find.byType(page), findsOneWidget);
      expect(app.cubits, initial);
      expect(app.friends.activeSubscriptions, 1);
    }
    expect(app.friends.watchedUsers, [guestUser.id]);
    expect(await router.routerDelegate.popRoute(), isTrue);
    await _settle(tester);
    expect(find.byType(HomeView), findsOneWidget);
    expect(await router.routerDelegate.popRoute(), isFalse);
  });

  testWidgets('a game exit starts a new shell on Play', (tester) async {
    final app = _AppHarness();
    final router = await app.pump(tester, AppRoutes.arena);
    final before = [...app.cubits];
    router.go(AppRoutes.roomGameOver('finished'));
    await _settle(tester);
    expect(key('home-tab-bar'), findsNothing);
    expect(before.every((cubit) => cubit.isClosed), isTrue);
    expect(app.friends.activeSubscriptions, 0);

    await tester.tap(find.byType(GameButton));
    await _settle(tester);
    expect(find.byType(HomeView), findsOneWidget);
    expect(app.friends.activeSubscriptions, 1);
    expect(app.cubits.length, 12);
  });

  testWidgets('sign-out disposes all cubits before a new account opens Me', (
    tester,
  ) async {
    final app = _AppHarness();
    final router = await app.pump(tester, AppRoutes.profile);
    final before = [...app.cubits];
    expect(find.text(guestUser.username), findsOneWidget);
    app.session.user = null;
    app.session.events.add(AuthLifecycleEvent.intentionalSignedOut);
    await _settle(tester);
    expect(find.byType(AuthView), findsOneWidget);
    expect(before.every((cubit) => cubit.isClosed), isTrue);
    expect(app.friends.activeSubscriptions, 0);

    app.session.user = const UserInfo(
      id: 'u2',
      username: 'Layla',
      email: 'layla@example.com',
      isAnonymous: false,
      isLegacyAccount: false,
    );
    app.session.events.add(AuthLifecycleEvent.signedIn);
    router.go(AppRoutes.profile);
    await _settle(tester);
    expect(find.text('Layla'), findsOneWidget);
    expect(find.text(guestUser.username), findsNothing);
    expect(key('player-avatar-dot'), findsNothing);
    expect(app.friends.watchedUsers, ['u1', 'u2']);
    expect(app.friends.activeSubscriptions, 1);
  });
}
