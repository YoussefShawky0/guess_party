import '../../../../helpers/critical_layout.dart';

import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/app_icon_fakes.dart';
import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/home_shell_harness.dart';
import '../../../../helpers/recording_analytics.dart';
import '../../../../helpers/rewards_fakes.dart';
import '../../../../helpers/stats_fakes.dart';
import '../../../friends/cubit/friends_fakes.dart' show failed;
import '../../../store/fake_avatar_trial_service.dart';
import '../../../store/fake_store_service.dart';

final _en = AppLocalizationsEn();
final _ar = AppLocalizationsAr();

const _summary = BadgeSummary(
  unlocked: 3,
  total: 9,
  gamesPlayed: 12,
  gamesWon: 5,
);

class _Repo extends FakeHomeRepository {
  _Repo(super.user, {this.failUpdate = false});

  bool failUpdate;
  int loads = 0;

  /// While set, a save waits for it.
  Completer<void>? hold;
  final saved = <String>[];

  /// What the next load answers (another account signing in).
  UserInfo? next;

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() async {
    loads++;
    return Right(next ?? user);
  }

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) async {
    saved.add(avatarId);
    await hold?.future;
    return failUpdate
        ? const Left<Failure, void>(ServerFailure('nope'))
        : const Right<Failure, void>(null);
  }
}

class _FriendsRepo extends Fake implements FriendsRepository {
  _FriendsRepo(this.result);

  final Either<Failure, FriendsOverview> result;

  @override
  ResultFuture<FriendsOverview> getOverview() async => result;
}

class _H {
  _H(this.repo, this.home, this.badges, this.store, this.router, this.pushed);

  final _Repo repo;
  final HomeCubit home;
  final BadgeSummaryCubit badges;
  final FakeBadgeSummaryStore store;
  final GoRouter router;

  /// Extra of the last push to the store page.
  final _Pushed pushed;
}

class _Pushed {
  Object? storeExtra;
}

StoreSnapshot _down({Set<StoreProduct> owned = const {}}) => StoreSnapshot(
  availability: StoreAvailability.unavailable,
  ownership: OwnershipStatus.cached,
  owned: owned,
);

UserInfo _user({String? avatarId, String name = 'Sam'}) => UserInfo(
  id: 'u1',
  username: name,
  isAnonymous: false,
  email: 'sam@example.com',
  isLegacyAccount: false,
  avatarId: avatarId,
);

AvatarTrialSnapshot _trialOf(String id) => AvatarTrialSnapshot(
  ready: true,
  active: AvatarTrial(
    avatarId: id,
    expiresAt: DateTime.now().toUtc().add(const Duration(hours: 5)),
  ),
  tried: {id},
);

Widget _withRewards(RewardsCubit? rewards, Widget app) =>
    rewards == null ? app : BlocProvider.value(value: rewards, child: app);

Future<_H> _pump(
  WidgetTester tester, {
  UserInfo? user,
  BadgeSummary? summary = _summary,
  Either<Failure, FriendsOverview>? friends,
  FakeStoreService? store,
  FakeAvatarTrialService? trial,
  RecordingAnalytics? analytics,
  bool failUpdate = false,
  Completer<void>? hold,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
  ThemeData? theme,
  RewardsCubit? rewards,
  AppIconService? appIcons,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final u = user ?? _user();
  final repo = _Repo(u, failUpdate: failUpdate)..hold = hold;
  final badgeStore = FakeBadgeSummaryStore(
    initial: summary == null ? null : {u.id: summary},
  );
  final badges = BadgeSummaryCubit(
    repository: FakeStatsRepository(statsFailure),
    store: badgeStore,
    userId: u.id,
  );
  final home = HomeCubit(repository: repo);
  final friendsCubit = FriendsCubit(
    repository: _FriendsRepo(
      friends ?? const Right(FriendsOverview(myFriendCode: 'ABCD2345')),
    ),
  );
  addTearDown(badges.close);
  addTearDown(home.close);
  addTearDown(friendsCubit.close);
  await home.loadUserInfo();
  await badges.load();
  await friendsCubit.load();
  repo.loads = 0;

  final record = _Pushed();
  Widget stub(String name) => Scaffold(body: Text('page:$name'));
  final router = testHomeShell(
    initialLocation: AppRoutes.profile,
    home: home,
    badges: badges,
    friends: friendsCubit,
    tabs: {
      AppRoutes.profile: ProfileView(
        storeService: store ?? FakeStoreService(availableSnapshot()),
        trialService: trial ?? FakeAvatarTrialService(),
        analytics: analytics ?? RecordingAnalytics(),
        appIcons: appIcons,
      ),
    },
    pages: [
      GoRoute(
        path: AppRoutes.store,
        builder: (_, state) {
          record.storeExtra = state.extra;
          return stub('store');
        },
      ),
      for (final route in [
        AppRoutes.stats,
        AppRoutes.settings,
        AppRoutes.accountUpgrade,
        AppRoutes.frames,
        AppRoutes.appIcon,
      ])
        GoRoute(path: route, builder: (_, __) => stub(route)),
    ],
  );
  addTearDown(router.dispose);

  await tester.pumpWidget(
    _withRewards(
      rewards,
      MaterialApp.router(
        routerConfig: router,
        theme: theme ?? AppTheme.darkTheme,
        locale: locale,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  repo.loads = 0;
  return _H(repo, home, badges, badgeStore, router, record);
}

/// Signing out leaves a spinner (the app's auth coordinator replaces the page
/// in the real app), so a test that signs out cannot settle.
Future<void> _pumpShort(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _tap(WidgetTester tester, String key, {bool settle = true}) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await _pumpShort(tester);
  }
}

Future<void> _tapLocked(WidgetTester tester, String id) async {
  await _tap(tester, 'profile-avatar-edit');
  final locked = find.byKey(Key('avatar-option-$id'));
  await tester.scrollUntilVisible(
    locked,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.ensureVisible(locked);
  await tester.pump();
  await tester.tap(locked);
  await tester.pumpAndSettle();
}

void main() {
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      await _pump(
        tester,
        user: _user(name: wideName),
        locale: locale,
        textScale: scale,
        size: size,
      );
      await expectReachableAction(
        tester,
        find.byKey(const Key('profile-avatar-edit')),
        size,
      );
    });
  }

  setUpAll(loadGameFonts);

  group('rows', () {
    testWidgets('a guest sees every row, the secure card and the numbers', (
      tester,
    ) async {
      await _pump(tester, user: guestUser);

      for (final key in [
        'profile-avatar-edit',
        'profile-friend-code',
        'profile-mini-stats',
        'profile-secure',
        'profile-stats',
        'profile-badges',
        'profile-store',
        'profile-logout',
      ]) {
        expect(find.byKey(Key(key)), findsOneWidget, reason: key);
      }
      expect(find.byKey(const Key('profile-settings')), findsOneWidget);
      expect(find.text('Sam'), findsOneWidget);
      expect(find.text(_en.profileSecureTitle), findsOneWidget);
      expect(find.text(_en.profileSecureBody), findsOneWidget);
      expect(find.text(_en.profileChange), findsOneWidget);
      // Games, wins, badges.
      expect(find.text('12'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('3/9'), findsOneWidget);
      expect(find.text(_en.profileGames), findsOneWidget);
      expect(find.text(_en.profileWins), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const Key('profile-mini-stats')),
          matching: find.text(_en.profileBadges),
        ),
        findsOneWidget,
      );
      expect(find.text(_en.profileWinsOnlineNote), findsOneWidget);
    });

    testWidgets('a secured account has no card; numbers wait for the data', (
      tester,
    ) async {
      await _pump(tester, summary: null);
      expect(find.text(_en.profileWinsOnlineNote), findsNothing);

      expect(find.byKey(const Key('profile-secure')), findsNothing);
      expect(find.byKey(const Key('profile-mini-stats')), findsNothing);
      expect(find.byKey(const Key('profile-stats')), findsOneWidget);
      expect(find.byKey(const Key('profile-logout')), findsOneWidget);
    });

    testWidgets('an account that only lacks a password still gets the card', (
      tester,
    ) async {
      await _pump(tester, user: needsPasswordUser);
      expect(find.byKey(const Key('profile-secure')), findsOneWidget);
    });

    testWidgets('the store row opens the store from the profile', (
      tester,
    ) async {
      final h = await _pump(tester);
      expect(find.text(_en.storeTitle), findsOneWidget);
      await _tap(tester, 'profile-store');

      expect(find.text('page:store'), findsOneWidget);
      expect(h.pushed.storeExtra, StoreSource.profile);
    });

    testWidgets('no store row while the store is down and nothing is owned', (
      tester,
    ) async {
      await _pump(tester, store: FakeStoreService(_down()));
      expect(find.byKey(const Key('profile-store')), findsNothing);
      expect(find.byKey(const Key('profile-logout')), findsOneWidget);
    });

    testWidgets('the store row stays when something is owned', (tester) async {
      await _pump(
        tester,
        store: FakeStoreService(_down(owned: {StoreProduct.avatarPack01})),
      );
      expect(find.byKey(const Key('profile-store')), findsOneWidget);
    });

    testWidgets('the store row follows the store while the page is open', (
      tester,
    ) async {
      final store = FakeStoreService(_down());
      await _pump(tester, store: store);
      expect(find.byKey(const Key('profile-store')), findsNothing);

      store.emit(availableSnapshot());
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('profile-store')), findsOneWidget);
    });

    testWidgets('stats and settings open their pages', (tester) async {
      await _pump(tester);
      await _tap(tester, 'profile-stats');
      expect(find.text('page:${AppRoutes.stats}'), findsOneWidget);
    });

    testWidgets('settings opens settings', (tester) async {
      await _pump(tester);
      await _tap(tester, 'profile-settings');
      expect(find.text('page:${AppRoutes.settings}'), findsOneWidget);
    });

    testWidgets('the secure card opens the upgrade page and refreshes after', (
      tester,
    ) async {
      final h = await _pump(tester, user: guestUser);
      await _tap(tester, 'profile-secure');
      expect(find.text('page:${AppRoutes.accountUpgrade}'), findsOneWidget);
      expect(h.repo.loads, 0);

      h.router.pop();
      await tester.pumpAndSettle();
      expect(h.repo.loads, 1);
    });
  });

  group('friend code', () {
    testWidgets('a tap copies it, the way the friends page does', (
      tester,
    ) async {
      final copied = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copied.add((call.arguments as Map)['text'] as String);
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await _pump(tester);

      expect(find.text('ABCD-2345'), findsOneWidget);
      expect(find.text(_en.profileFriendCode), findsOneWidget);
      await _tap(tester, 'profile-friend-code');

      expect(copied, ['ABCD-2345']);
      expect(find.text(_en.friendCodeCopied), findsOneWidget);
    });

    testWidgets('the code reads left to right in Arabic', (tester) async {
      await _pump(tester, locale: const Locale('ar'));
      final code = find.text('ABCD-2345');
      expect(code, findsOneWidget);
      expect(Directionality.of(tester.element(code)), TextDirection.ltr);
      expect(find.text(_ar.profileFriendCode), findsOneWidget);
    });

    testWidgets('a failed friends load shows no code and breaks nothing', (
      tester,
    ) async {
      await _pump(
        tester,
        friends: failed<FriendsOverview>(AppErrorCode.friendCodeNotFound),
      );
      expect(find.byKey(const Key('profile-friend-code')), findsNothing);
      expect(find.byKey(const Key('profile-stats')), findsOneWidget);
      expect(find.text('Sam'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('frames and the flame picture', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    final expires = rewardsNow.add(const Duration(days: 12));

    Future<void> release(WidgetTester tester, RewardsCubit rewards) async {
      await tester.pumpWidget(const SizedBox());
      await tester.runAsync(rewards.close);
    }

    Future<void> openFlameTile(WidgetTester tester) async {
      await _tap(tester, 'profile-avatar-edit');
      final flame = find.byKey(const Key('avatar-option-a49'));
      await tester.scrollUntilVisible(
        flame,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(flame);
      await tester.pump();
    }

    testWidgets('the Your frame row sits between badges and stats', (
      tester,
    ) async {
      final h = await _pump(tester);
      final badges = tester.getTopLeft(find.byKey(const Key('profile-badges')));
      final frames = tester.getTopLeft(find.byKey(const Key('profile-frames')));
      final stats = tester.getTopLeft(find.byKey(const Key('profile-stats')));
      expect(badges.dy, lessThan(frames.dy));
      expect(frames.dy, lessThan(stats.dy));
      expect(find.text(_en.framesTitle), findsOneWidget);

      await _tap(tester, 'profile-frames');
      expect(find.text('page:${AppRoutes.frames}'), findsOneWidget);
      expect(h.router.state.uri.path, AppRoutes.frames);
    });

    testWidgets('the App icon row follows the frames row and opens its page', (
      tester,
    ) async {
      final h = await _pump(tester, appIcons: FakeAppIconService());
      final frames = tester.getTopLeft(find.byKey(const Key('profile-frames')));
      final icon = tester.getTopLeft(find.byKey(const Key('profile-app-icon')));
      final stats = tester.getTopLeft(find.byKey(const Key('profile-stats')));
      expect(frames.dy, lessThan(icon.dy));
      expect(icon.dy, lessThan(stats.dy));
      expect(find.text(_en.appIconTitle), findsOneWidget);

      await _tap(tester, 'profile-app-icon');
      expect(h.router.state.uri.path, AppRoutes.appIcon);
    });

    testWidgets('the App icon row is in Arabic', (tester) async {
      await _pump(
        tester,
        locale: const Locale('ar'),
        appIcons: FakeAppIconService(),
      );
      expect(find.text(_ar.appIconTitle), findsOneWidget);
      expect(_ar.appIconTitle, 'أيقونة التطبيق');
    });

    testWidgets('no App icon row where the icon cannot change', (tester) async {
      await _pump(tester, appIcons: FakeAppIconService(isSupported: false));
      expect(find.byKey(const Key('profile-app-icon')), findsNothing);
    });

    testWidgets('no App icon row without a service', (tester) async {
      await _pump(tester);
      expect(find.byKey(const Key('profile-app-icon')), findsNothing);
      expect(find.byKey(const Key('profile-frames')), findsOneWidget);
    });
    testWidgets('the row says "Your frame" in Arabic', (tester) async {
      await _pump(tester, locale: const Locale('ar'));
      expect(find.text(_ar.framesTitle), findsOneWidget);
      expect(_ar.framesTitle, 'إطار الأفاتار');
    });

    testWidgets('the picture wears the frame of the account', (tester) async {
      final rewards = await loadedRewards(
        FakeRewardsRepository.answering(
          rewardsSnapshot(frame: FrameId.moon, moon: true),
        ),
      );
      await _pump(tester, rewards: rewards);
      final face = tester.widget<PlayerAvatar>(
        find.descendant(
          of: find.byKey(const Key('profile-avatar-edit')),
          matching: find.byType(PlayerAvatar),
        ),
      );
      expect(face.frameId, FrameId.moon);
      await release(tester, rewards);
    });

    testWidgets('the flame tile is there but locked until it is earned', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(rewardsSnapshot());
      final rewards = await loadedRewards(repo);
      await _pump(tester, rewards: rewards);
      await openFlameTile(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('avatar-option-a49')),
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsOneWidget,
      );

      // Tapping it shows how to earn it, and picks nothing.
      await tester.tap(find.byKey(const Key('avatar-option-a49')));
      await tester.pumpAndSettle();
      expect(find.text('page:${AppRoutes.frames}'), findsOneWidget);
      expect(repo.flames, isEmpty);
      await release(tester, rewards);
    });

    testWidgets('an owned flame is used through the flame switch', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(flameExpires: expires),
      );
      final rewards = await loadedRewards(repo);
      final h = await _pump(tester, rewards: rewards);
      await openFlameTile(tester);
      expect(
        find.descendant(
          of: find.byKey(const Key('avatar-option-a49')),
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsNothing,
      );

      repo.save = () async =>
          Right(rewardsSnapshot(flameExpires: expires, flameEquipped: true));
      await tester.tap(find.byKey(const Key('avatar-option-a49')));
      await tester.pumpAndSettle();
      expect(repo.flames, [true]);
      // The saved avatar of the account is not touched.
      expect(h.repo.saved, isEmpty);
      await release(tester, rewards);
    });

    testWidgets('choosing another avatar turns the flame off', (tester) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(flameExpires: expires, flameEquipped: true),
      );
      final rewards = await loadedRewards(repo);
      final h = await _pump(tester, rewards: rewards);
      await _tap(tester, 'profile-avatar-edit');
      repo.save = () async => Right(rewardsSnapshot(flameExpires: expires));
      await tester.tap(find.byKey(const Key('avatar-option-a03')));
      await tester.pumpAndSettle();

      expect(h.repo.saved, ['a03']);
      expect(repo.flames, [false]);
      expect(rewards.state.snapshot?.flameEquipped, isFalse);
      await release(tester, rewards);
    });

    testWidgets('without the rewards the picker still works', (tester) async {
      final h = await _pump(tester);
      await _tap(tester, 'profile-avatar-edit');
      await tester.tap(find.byKey(const Key('avatar-option-a03')));
      await tester.pumpAndSettle();
      expect(h.repo.saved, ['a03']);
    });
  });

  group('avatar', () {
    testWidgets('an owned pack can be picked and is saved', (tester) async {
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        store: FakeStoreService(
          availableSnapshot(owned: {StoreProduct.avatarPack02}),
        ),
      );
      await _tap(tester, 'profile-avatar-edit');
      final animal = find.byKey(const Key('avatar-option-a40'));
      await tester.scrollUntilVisible(
        animal,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(animal);
      await tester.pump();
      await tester.tap(animal);
      await tester.pumpAndSettle();

      expect(h.repo.saved, ['a40']);
      expect((h.home.state as HomeLoaded).userInfo.avatarId, 'a40');
    });

    testWidgets('the picker treats the running trial as usable', (
      tester,
    ) async {
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        trial: FakeAvatarTrialService(initial: _trialOf('a25')),
      );
      await _tap(tester, 'profile-avatar-edit');
      final option = find.byKey(const Key('avatar-option-a25'));
      await tester.scrollUntilVisible(
        option,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(option);
      await tester.pump();
      expect(find.byKey(const Key('avatar-trial-badge')), findsOneWidget);
      expect(find.text('24h'), findsOneWidget);

      await tester.tap(option);
      await tester.pumpAndSettle();
      expect(h.repo.saved, ['a25']);
    });

    testWidgets('a locked avatar opens its sheet; "See the store" goes on', (
      tester,
    ) async {
      final h = await _pump(tester, user: _user(avatarId: 'a02'));
      await _tapLocked(tester, 'a25');

      expect(find.byKey(const Key('locked-avatar-large')), findsOneWidget);
      await tester.tap(find.byKey(const Key('locked-see-store')));
      await tester.pumpAndSettle();

      expect(find.text('page:store'), findsOneWidget);
      expect(h.pushed.storeExtra, StoreSource.avatarPicker);
      expect(h.repo.saved, isEmpty);
    });

    testWidgets('buying the pack saves the tapped avatar', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        store: store,
      );
      await _tapLocked(tester, 'a25');
      expect(h.repo.saved, isEmpty);

      store.emit(availableSnapshot(owned: {StoreProduct.avatarPack01}));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('locked-avatar-large')), findsNothing);
      expect(h.repo.saved, ['a25']);
    });

    testWidgets('earning the trial saves the avatar once', (tester) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final analytics = RecordingAnalytics();
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        trial: trial,
        analytics: analytics,
      );
      await _tapLocked(tester, 'a25');
      await tester.tap(find.byKey(const Key('locked-watch-ad')));
      await tester.pump();

      trial.finishWatch(AvatarTrialResult.earned);
      await tester.pumpAndSettle();

      expect(h.repo.saved, ['a25']);
      expect((h.home.state as HomeLoaded).userInfo.avatarId, 'a25');
      expect(analytics.names, contains('avatar_trial_earned'));
    });

    testWidgets('an avatar changed meanwhile is not overwritten', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        trial: trial,
      );
      await _tapLocked(tester, 'a25');
      await tester.tap(find.byKey(const Key('locked-watch-ad')));
      await tester.pump();

      await h.home.changeAvatar('a05');
      trial.finishWatch(AvatarTrialResult.earned);
      await tester.pumpAndSettle();

      expect(h.repo.saved, ['a05']);
      expect((h.home.state as HomeLoaded).userInfo.avatarId, 'a05');
    });

    testWidgets('another account signed in meanwhile gets nothing', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        trial: trial,
      );
      await _tapLocked(tester, 'a25');
      await tester.tap(find.byKey(const Key('locked-watch-ad')));
      await tester.pump();

      h.repo.next = const UserInfo(
        id: 'u2',
        username: 'Kim',
        isAnonymous: false,
        email: 'kim@example.com',
        isLegacyAccount: false,
        avatarId: 'a02',
      );
      await h.home.loadUserInfo();
      trial.finishWatch(AvatarTrialResult.earned);
      await tester.pumpAndSettle();

      expect(h.repo.saved, isEmpty);
      expect((h.home.state as HomeLoaded).userInfo.id, 'u2');
    });

    testWidgets('a failed save says so once, on this page', (tester) async {
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        failUpdate: true,
      );
      await _tap(tester, 'profile-avatar-edit');
      await tester.tap(find.byKey(const Key('avatar-option-a05')));
      await tester.pumpAndSettle();

      expect(h.repo.saved, ['a05']);
      expect(find.text(_en.avatarSaveFailed), findsOneWidget);
      expect((h.home.state as HomeLoaded).userInfo.avatarId, 'a02');
    });

    testWidgets('a failure that lands while another page is on top is said '
        'once', (tester) async {
      final hold = Completer<void>();
      final h = await _pump(
        tester,
        user: _user(avatarId: 'a02'),
        failUpdate: true,
        hold: hold,
      );
      await _tap(tester, 'profile-avatar-edit');
      await tester.tap(find.byKey(const Key('avatar-option-a05')));
      await tester.pumpAndSettle();
      await _tap(tester, 'profile-stats');
      expect(find.text('page:${AppRoutes.stats}'), findsOneWidget);

      hold.complete();
      await tester.pumpAndSettle();

      expect(h.repo.saved, ['a05']);
      expect(find.text(_en.avatarSaveFailed), findsNothing);
      h.router.pop();
      await _pumpShort(tester);
      expect(find.text(_en.avatarSaveFailed), findsOneWidget);
    });
    testWidgets('a new name and avatar from the shared cubit show at once', (
      tester,
    ) async {
      final h = await _pump(tester);
      expect(find.text('Sam'), findsOneWidget);

      h.repo.next = _user(name: 'Kai');
      await h.home.refreshUserInfo();
      await tester.pumpAndSettle();
      expect(find.text('Kai'), findsOneWidget);
    });
  });

  group('logout', () {
    testWidgets('a full account logs out directly and clears the cache', (
      tester,
    ) async {
      final h = await _pump(tester);
      await _tap(tester, 'profile-logout', settle: false);

      expect(find.byType(AlertDialog), findsNothing);
      expect(h.repo.signOutCalls, 1);
      expect(h.store.cleared, ['u1']);
    });

    testWidgets('a double tap logs out once', (tester) async {
      final h = await _pump(tester);
      final row = find.byKey(const Key('profile-logout'));
      await tester.ensureVisible(row);
      await tester.pump();
      await tester.tap(row);
      await tester.tap(row);
      await _pumpShort(tester);

      expect(h.repo.signOutCalls, 1);
    });

    testWidgets('a slow avatar save does not block logging out', (
      tester,
    ) async {
      final h = await _pump(tester);
      final hold = h.repo.hold = Completer<void>();
      final save = h.home.changeAvatar('a03');
      await tester.pump();
      await _tap(tester, 'profile-logout', settle: false);

      expect(h.repo.signOutCalls, 1);
      hold.complete();
      await save;
      await _pumpShort(tester);
    });

    testWidgets('a guest sees the warning; a barrier tap cancels', (
      tester,
    ) async {
      final h = await _pump(tester, user: guestUser);
      await _tap(tester, 'profile-logout');

      expect(find.text(_en.guestLogoutWarning), findsOneWidget);
      expect(find.text(_en.secureAccount), findsOneWidget);
      expect(find.text(_en.logoutAnyway), findsOneWidget);

      await tester.tapAt(const Offset(5, 5));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(h.repo.signOutCalls, 0);
      expect(h.store.cleared, isEmpty);
    });

    testWidgets('a guest can log out anyway', (tester) async {
      final h = await _pump(tester, user: guestUser);
      await _tap(tester, 'profile-logout');
      await tester.tap(find.byKey(const Key('guest-logout-anyway')));
      await _pumpShort(tester);

      expect(h.repo.signOutCalls, 1);
      expect(h.store.cleared, ['u1']);
    });

    testWidgets('"Secure account" in the dialog does not log out', (
      tester,
    ) async {
      final h = await _pump(tester, user: guestUser);
      await _tap(tester, 'profile-logout');
      await tester.tap(find.byKey(const Key('guest-logout-secure')));
      await tester.pumpAndSettle();

      expect(find.text('page:${AppRoutes.accountUpgrade}'), findsOneWidget);
      expect(h.repo.signOutCalls, 0);
    });
  });

  group('route', () {
    testWidgets('the back button shows only when the page can pop', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byType(BackButton), findsNothing);
    });

    testWidgets('a deep link reads the shared cubits', (tester) async {
      await _pump(tester, user: guestUser);
      expect(find.byKey(const Key('profile-stats')), findsOneWidget);
      expect(find.byKey(const Key('profile-secure')), findsOneWidget);
      expect(find.text('ABCD-2345'), findsOneWidget);
      expect(find.text('3/9'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('shared cubits that are loaded show no loading at all', (
      tester,
    ) async {
      await _pump(tester);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('accessibility', () {
    testWidgets('targets are 44 px or more and carry labels', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, user: guestUser);

      for (final key in [
        'profile-avatar-edit',
        'profile-friend-code',
        'profile-secure',
        'profile-stats',
        'profile-store',
        'profile-settings',
        'profile-logout',
      ]) {
        final size = tester.getSize(find.byKey(Key(key)));
        expect(size.height, greaterThanOrEqualTo(44), reason: key);
        expect(size.width, greaterThanOrEqualTo(44), reason: key);
      }
      expect(find.bySemanticsLabel(_en.changeAvatar), findsOneWidget);
      expect(find.bySemanticsLabel(_en.statsTitle), findsOneWidget);
      expect(find.bySemanticsLabel(_en.logout), findsOneWidget);
      expect(
        find.bySemanticsLabel(_en.badgeCountSemantics(3, 9)),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('${_en.profileFriendCode}: ABCD-2345'),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('in Arabic "3/9" keeps its order and rows are flat', (
      tester,
    ) async {
      await _pump(tester, locale: const Locale('ar'));

      final badges = tester.widget<Text>(find.text('3/9'));
      expect(badges.textDirection, TextDirection.ltr);

      final row = find.byKey(const Key('profile-stats'));
      expect(
        find.descendant(of: row, matching: find.byIcon(Icons.chevron_right)),
        findsNothing,
      );
      final icon = find.descendant(of: row, matching: find.byType(Image));
      final label = find.descendant(of: row, matching: find.byType(Text));
      // The icon starts at the right edge, the text follows to its left.
      expect(tester.getCenter(label).dx, lessThan(tester.getCenter(icon).dx));
    });
  });

  group('layout', () {
    for (final locale in ['en', 'ar']) {
      for (final dark in [true, false]) {
        testWidgets('no overflow at 320x640 and text 1.3 ($locale, '
            '${dark ? 'dark' : 'light'})', (tester) async {
          await _pump(
            tester,
            user: _user(name: 'A really long player name that wraps around'),
            locale: Locale(locale),
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            textScale: 1.3,
            size: const Size(320, 640),
            store: FakeStoreService(availableSnapshot()),
          );
          expect(find.byKey(const Key('profile-friend-code')), findsOneWidget);
          expect(find.byKey(const Key('profile-mini-stats')), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Everything is reachable by scrolling.
          await tester.ensureVisible(find.byKey(const Key('profile-logout')));
          await tester.pump();
          expect(tester.takeException(), isNull);
        });

        testWidgets(
          'a guest page fits too ($locale, ${dark ? 'dark' : 'light'})',
          (tester) async {
            await _pump(
              tester,
              user: guestUser,
              locale: Locale(locale),
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              textScale: 1.3,
              size: const Size(320, 640),
            );
            expect(find.byKey(const Key('profile-secure')), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}
