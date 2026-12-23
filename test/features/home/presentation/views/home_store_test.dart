import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/recording_analytics.dart';
import '../../../../helpers/stats_fakes.dart';
import '../../../store/fake_avatar_trial_service.dart';
import '../../../store/fake_store_service.dart';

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

final _en = AppLocalizationsEn();
final _ar = AppLocalizationsAr();

class _Repo extends FakeHomeRepository {
  _Repo(super.user, {this.failUpdate = false});

  bool failUpdate;
  final saved = <String>[];

  /// What the next load answers (another account signing in).
  UserInfo? next;

  /// While set, a save waits for it.
  Completer<void>? hold;

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() async =>
      Right(next ?? user);

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) async {
    saved.add(avatarId);
    await hold?.future;
    return failUpdate
        ? const Left<Failure, void>(ServerFailure('nope'))
        : const Right<Failure, void>(null);
  }
}

class _Pushed {
  Object? extra;
  int count = 0;
}

UserInfo _user({String? avatarId}) => UserInfo(
  id: 'u1',
  username: 'Sam',
  isAnonymous: false,
  email: 'sam@example.com',
  isLegacyAccount: false,
  avatarId: avatarId,
);

late HomeCubit _home;
late GoRouter _router;

Future<(_Repo, _Pushed)> _pump(
  WidgetTester tester,
  FakeStoreService store, {
  FakeAvatarTrialService? trial,
  RecordingAnalytics? analytics,
  UserInfo? user,
  bool failUpdate = false,
  Completer<void>? hold,
  bool preload = false,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final u = user ?? _user();
  final repo = _Repo(u, failUpdate: failUpdate)..hold = hold;
  final fakeStore = FakeBadgeSummaryStore();
  final summary = BadgeSummaryCubit(
    repository: FakeStatsRepository(statsFailure),
    store: fakeStore,
    userId: u.id,
  );
  final home = HomeCubit(repository: repo);
  _home = home;
  addTearDown(summary.close);
  addTearDown(home.close);
  final pushed = _Pushed();
  // A cubit that is already loaded when Home appears sends no new "loaded".
  if (preload) await home.loadUserInfo();

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: preload ? home : (home..loadUserInfo())),
            BlocProvider.value(value: summary..load()),
          ],
          child: HomeView(
            config: _config,
            bannerStore: fakeStore,
            storeService: store,
            trialService: trial,
            analytics: analytics,
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.store,
        builder: (_, state) {
          pushed
            ..extra = state.extra
            ..count += 1;
          return const Scaffold(body: Text('page:store'));
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  _router = router;

  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.darkTheme,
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
  );
  await _settle(tester);
  return (repo, pushed);
}

/// Home has endless animations: never `pumpAndSettle`. Two short pumps
/// deliver cubit events, then 3 s drain the update-check delay.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump(const Duration(seconds: 3));
}

/// Sheets and routes slide in; Home never settles, so step by hand.
Future<void> _advance(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

Future<void> _openProfile(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('home-profile-chip')));
  await _advance(tester);
}

/// Opens the profile, the picker and taps the locked avatar [id].
Future<void> _tapLocked(WidgetTester tester, String id) async {
  await _openProfile(tester);
  await tester.tap(find.byKey(const Key('profile-avatar-edit')));
  await _advance(tester);
  final locked = find.byKey(Key('avatar-option-$id'));
  await tester.scrollUntilVisible(
    locked,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.ensureVisible(locked);
  await tester.pump();
  await tester.tap(locked);
  await _advance(tester);
}

AvatarTrialSnapshot _trialOf(
  String id, {
  Set<String> tried = const {},
  bool active = true,
}) => AvatarTrialSnapshot(
  ready: true,
  active: active
      ? AvatarTrial(
          avatarId: id,
          expiresAt: DateTime.now().toUtc().add(const Duration(hours: 5)),
        )
      : null,
  tried: {...tried, id},
);

StoreSnapshot _down({Set<StoreProduct> owned = const {}}) => StoreSnapshot(
  availability: StoreAvailability.unavailable,
  ownership: OwnershipStatus.cached,
  owned: owned,
);

void main() {
  setUpAll(loadGameFonts);

  group('profile sheet', () {
    testWidgets('has a Store row that opens the store', (tester) async {
      final (_, pushed) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
      );
      await _openProfile(tester);

      expect(find.byKey(const Key('profile-store')), findsOneWidget);
      expect(find.text(_en.storeTitle), findsOneWidget);
      await tester.tap(find.byKey(const Key('profile-store')));
      await _advance(tester);

      expect(find.text('page:store'), findsOneWidget);
      expect(pushed.extra, StoreSource.profile);
    });

    testWidgets('hidden when the store is down and nothing is owned', (
      tester,
    ) async {
      await _pump(tester, FakeStoreService(_down()));
      await _openProfile(tester);
      expect(find.byKey(const Key('profile-logout')), findsOneWidget);
      expect(find.byKey(const Key('profile-store')), findsNothing);
    });

    testWidgets('shown when the store is down but something is owned', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeStoreService(_down(owned: {StoreProduct.avatarPack01})),
      );
      await _openProfile(tester);
      expect(find.byKey(const Key('profile-store')), findsOneWidget);
    });

    // Home's own top bar is 28 px too wide at 320x640 with text 1.3 (not part
    // of this change; home_top_bar.dart is untouched). So the sheet with the
    // Store row is compared with the sheet without it: same result.
    for (final locale in ['en', 'ar']) {
      for (final (size, scale) in [
        (const Size(320, 640), 1.3),
        (const Size(360, 640), 1.0),
      ]) {
        testWidgets(
          'the Store row adds no overflow ($locale ${size.width.toInt()}x'
          '${size.height.toInt()} @$scale)',
          (tester) async {
            await _pump(
              tester,
              FakeStoreService(_down()),
              locale: Locale(locale),
              textScale: scale,
              size: size,
            );
            await _openProfile(tester);
            expect(find.byKey(const Key('profile-store')), findsNothing);
            final baseline = tester.takeException()?.toString();

            await _pump(
              tester,
              FakeStoreService(availableSnapshot()),
              locale: Locale(locale),
              textScale: scale,
              size: size,
            );
            await _openProfile(tester);
            expect(find.byKey(const Key('profile-store')), findsOneWidget);
            expect(
              find.text(locale == 'en' ? _en.storeTitle : _ar.storeTitle),
              findsOneWidget,
            );
            expect(tester.takeException()?.toString(), baseline);
          },
        );
      }
    }
  });
  group('avatar picker from Home', () {
    testWidgets('a locked avatar opens its sheet; "See the store" goes on', (
      tester,
    ) async {
      final (repo, pushed) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        user: _user(avatarId: 'a02'),
      );
      await _tapLocked(tester, 'a25');

      expect(find.byKey(const Key('locked-avatar-large')), findsOneWidget);
      expect(find.text('page:store'), findsNothing);
      await tester.tap(find.byKey(const Key('locked-see-store')));
      await _advance(tester);

      expect(find.text('page:store'), findsOneWidget);
      expect(pushed.extra, StoreSource.avatarPicker);
      expect(repo.saved, isEmpty);
    });

    testWidgets('an owned pack can be picked and is saved', (tester) async {
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot(owned: {StoreProduct.avatarPack02})),
        user: _user(avatarId: 'a02'),
      );
      await _openProfile(tester);
      await tester.tap(find.byKey(const Key('profile-avatar-edit')));
      await _advance(tester);

      final animal = find.byKey(const Key('avatar-option-a40'));
      await tester.scrollUntilVisible(
        animal,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(animal);
      await tester.pump();
      await tester.tap(animal);
      await _advance(tester);

      expect(repo.saved, ['a40']);
    });
  });

  group('locked avatar sheet from Home', () {
    testWidgets('buying the pack saves the tapped avatar to the profile', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      final (repo, _) = await _pump(
        tester,
        store,
        user: _user(avatarId: 'a02'),
      );
      await _tapLocked(tester, 'a25');
      expect(repo.saved, isEmpty);

      store.emit(availableSnapshot(owned: {StoreProduct.avatarPack01}));
      await _advance(tester);

      expect(find.byKey(const Key('locked-avatar-large')), findsNothing);
      expect(repo.saved, ['a25']);
    });

    testWidgets('earning the trial saves it and the avatar then stays', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final analytics = RecordingAnalytics();
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        analytics: analytics,
        user: _user(avatarId: 'a02'),
      );
      await _tapLocked(tester, 'a25');
      await tester.tap(find.byKey(const Key('locked-watch-ad')));
      await tester.pump();
      expect(find.byKey(const Key('locked-watch-ad')), findsOneWidget);

      trial.finishWatch(AvatarTrialResult.earned);
      await _advance(tester);
      await _settle(tester);

      // Saved once; the running trial keeps it, nothing puts a free one back.
      expect(repo.saved, ['a25']);
      expect((_home.state as HomeLoaded).userInfo.avatarId, 'a25');
      expect(analytics.names, contains('avatar_trial_earned'));
    });

    testWidgets('a profile avatar changed meanwhile is not overwritten', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a02'),
      );
      await _tapLocked(tester, 'a25');
      await tester.tap(find.byKey(const Key('locked-watch-ad')));
      await tester.pump();

      await _home.changeAvatar('a05');
      trial.finishWatch(AvatarTrialResult.earned);
      await _advance(tester);

      expect(repo.saved, ['a05']);
      expect((_home.state as HomeLoaded).userInfo.avatarId, 'a05');
    });

    testWidgets('another account signed in meanwhile gets nothing applied', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a02'),
      );
      await _tapLocked(tester, 'a25');
      await tester.tap(find.byKey(const Key('locked-watch-ad')));
      await tester.pump();

      repo.next = const UserInfo(
        id: 'u2',
        username: 'Kim',
        isAnonymous: false,
        email: 'kim@example.com',
        isLegacyAccount: false,
        avatarId: 'a02',
      );
      await _home.loadUserInfo();
      trial.finishWatch(AvatarTrialResult.earned);
      await _advance(tester);

      expect(repo.saved, isEmpty);
      expect((_home.state as HomeLoaded).userInfo.id, 'u2');
    });

    testWidgets('the picker treats the running trial as usable, with a badge', (
      tester,
    ) async {
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: FakeAvatarTrialService(initial: _trialOf('a25')),
        user: _user(avatarId: 'a02'),
      );
      await _openProfile(tester);
      await tester.tap(find.byKey(const Key('profile-avatar-edit')));
      await _advance(tester);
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
      await _advance(tester);
      expect(repo.saved, ['a25']);
    });
  });

  group('avatar reconciliation', () {
    final expected = AvatarCatalog.defaultFor('u1');

    testWidgets('a running trial keeps its avatar', (tester) async {
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: FakeAvatarTrialService(initial: _trialOf('a30')),
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, isEmpty);
    });

    testWidgets('waits until the saved trials are loaded', (tester) async {
      final trial = FakeAvatarTrialService(
        initial: const AvatarTrialSnapshot(),
      );
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, isEmpty);

      trial.emit(_trialOf('a30'));
      await _settle(tester);
      expect(repo.saved, isEmpty, reason: 'loaded, and the trial is running');
    });

    testWidgets('loaded with no trial left: back to the free default', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(
        initial: const AvatarTrialSnapshot(),
      );
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, isEmpty);

      trial.emit(const AvatarTrialSnapshot(ready: true));
      await _settle(tester);
      expect(repo.saved, [expected]);
    });

    testWidgets('an owned avatar wins over an expired trial', (tester) async {
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot(owned: {StoreProduct.avatarPack01})),
        trial: FakeAvatarTrialService(initial: _trialOf('a30', active: false)),
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, isEmpty);
      expect(find.text(_en.avatarTrialOver), findsNothing);
    });

    testWidgets('expiry puts the free avatar back and says so once', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(initial: _trialOf('a30'));
      final analytics = RecordingAnalytics();
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        analytics: analytics,
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, isEmpty);
      expect(find.text(_en.avatarTrialOver), findsNothing);

      trial.emit(_trialOf('a30', active: false));
      await _settle(tester);

      expect(repo.saved, [expected]);
      expect(find.text(_en.avatarTrialOver), findsOneWidget);
      expect(analytics.names, ['avatar_trial_ended']);
      expect((analytics.events.single as AvatarSheetEvent).params, {
        'product': 'avatar_pack_01',
      });

      // More news changes nothing and says nothing more.
      trial.emit(_trialOf('a30', active: false));
      await _settle(tester);
      expect(repo.saved, [expected]);
      expect(analytics.names, ['avatar_trial_ended']);

      // The line leads to that pack's sheet.
      await tester.tap(find.text(_en.avatarTrialOverAction));
      await _advance(tester);
      expect(find.byKey(const Key('locked-avatar-large')), findsOneWidget);
      expect(find.text(_en.storeDisguisesTitle), findsOneWidget);
    });

    testWidgets('the line does not follow the player out of Home', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(initial: _trialOf('a30'));
      await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a30'),
      );
      trial.emit(_trialOf('a30', active: false));
      await _settle(tester);
      expect(find.text(_en.avatarTrialOver), findsOneWidget);

      // Into a room or a game, Home is gone and so is its line.
      _router.go(AppRoutes.store);
      await _advance(tester);
      await _advance(tester);
      expect(find.text('page:store'), findsOneWidget);
      expect(find.text(_en.avatarTrialOver), findsNothing);
    });

    testWidgets('a room opened over Home (push) takes the line away', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(initial: _trialOf('a30'));
      await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a30'),
      );
      trial.emit(_trialOf('a30', active: false));
      await _settle(tester);
      expect(find.text(_en.avatarTrialOver), findsOneWidget);

      // Create and Join room use push: Home stays mounted underneath.
      unawaited(_router.push<void>(AppRoutes.store));
      await _advance(tester);
      await _advance(tester);
      expect(find.text('page:store'), findsOneWidget);
      expect(find.text(_en.avatarTrialOver), findsNothing);
    });

    testWidgets('an expiry during the picker or sheet is noticed after', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(initial: _trialOf('a30'));
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a30'),
      );
      await _tapLocked(tester, 'a25');
      trial.emit(_trialOf('a30', active: false));
      await _settle(tester);
      expect(repo.saved, isEmpty, reason: 'a sheet covers Home');

      await tester.tap(find.byKey(const Key('locked-close')));
      await _advance(tester);
      await _settle(tester);
      expect(repo.saved, [expected]);
    });

    testWidgets('a Home opened on an already loaded profile reconciles', (
      tester,
    ) async {
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: FakeAvatarTrialService(),
        user: _user(avatarId: 'a30'),
        preload: true,
      );
      expect(repo.saved, [expected]);
    });

    testWidgets('a refund of an avatar never tried says nothing', (
      tester,
    ) async {
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: FakeAvatarTrialService(),
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, [expected]);
      expect(find.text(_en.avatarTrialOver), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a failed reset waits for the next resume, then tries again', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      final (repo, _) = await _pump(
        tester,
        store,
        trial: FakeAvatarTrialService(),
        user: _user(avatarId: 'a30'),
        failUpdate: true,
      );
      expect(repo.saved, [expected]);

      store.emit(availableSnapshot(isTestStore: true));
      await _settle(tester);
      await _home.loadUserInfo();
      await _settle(tester);
      expect(repo.saved, [expected], reason: 'no endless retry');
      expect(find.byType(SnackBar), findsNothing);

      repo.failUpdate = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _settle(tester);
      expect(repo.saved, [expected, expected]);
      expect((_home.state as HomeLoaded).userInfo.avatarId, expected);
    });

    testWidgets('a slow reset is not repeated by more news', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final trial = FakeAvatarTrialService();
      final hold = Completer<void>();
      final (repo, _) = await _pump(
        tester,
        store,
        trial: trial,
        user: _user(avatarId: 'a30'),
        hold: hold,
      );
      expect(repo.saved, [expected]);
      expect(_home.isSavingAvatar, isTrue);

      store.emit(availableSnapshot(isTestStore: true));
      trial.emit(const AvatarTrialSnapshot(ready: true));
      await _settle(tester);
      expect(repo.saved, [expected]);

      hold.complete();
      await _settle(tester);
      expect(repo.saved, [expected]);
      expect(_home.isSavingAvatar, isFalse);
    });

    testWidgets('only while Home is the current route', (tester) async {
      final trial = FakeAvatarTrialService(initial: _trialOf('a30'));
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        user: _user(avatarId: 'a30'),
      );
      unawaited(_router.push<void>(AppRoutes.store));
      await _advance(tester);
      expect(find.text('page:store'), findsOneWidget);

      trial.emit(_trialOf('a30', active: false));
      await _settle(tester);
      expect(repo.saved, isEmpty, reason: 'covered by another screen');

      _router.pop();
      await _advance(tester);
      await _settle(tester);
      expect(repo.saved, [expected], reason: 'noticed when Home is back');
    });
  });

  group('refund repair', () {
    final expected = AvatarCatalog.defaultFor('u1');

    testWidgets('confirmed without the pack: back to the free default, once', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      final (repo, _) = await _pump(
        tester,
        store,
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, [expected]);

      // More store news must not repair again.
      store.emit(availableSnapshot(isTestStore: true));
      await _settle(tester);
      expect(repo.saved, [expected]);
    });

    testWidgets('waits for the store to confirm, whenever that happens', (
      tester,
    ) async {
      final store = FakeStoreService(
        availableSnapshot(ownership: OwnershipStatus.checking),
      );
      final (repo, _) = await _pump(
        tester,
        store,
        user: _user(avatarId: 'a30'),
      );
      expect(repo.saved, isEmpty);

      store.emit(availableSnapshot(ownership: OwnershipStatus.cached));
      await _settle(tester);
      expect(repo.saved, isEmpty, reason: 'a cached answer is not proof');

      store.emit(availableSnapshot());
      await _settle(tester);
      expect(repo.saved, [expected]);
    });

    testWidgets('leaves alone what is still usable or free', (tester) async {
      final owned = FakeStoreService(
        availableSnapshot(owned: {StoreProduct.avatarPack01}),
      );
      final (ownedRepo, _) = await _pump(
        tester,
        owned,
        user: _user(avatarId: 'a30'),
      );
      expect(ownedRepo.saved, isEmpty);

      final pass = FakeStoreService(
        availableSnapshot(owned: {StoreProduct.partyPass}),
      );
      final (passRepo, _) = await _pump(
        tester,
        pass,
        user: _user(avatarId: 'a40'),
      );
      expect(passRepo.saved, isEmpty);

      final free = FakeStoreService(availableSnapshot());
      final (freeRepo, _) = await _pump(
        tester,
        free,
        user: _user(avatarId: 'a02'),
      );
      expect(freeRepo.saved, isEmpty);

      final none = FakeStoreService(availableSnapshot());
      final (noneRepo, _) = await _pump(tester, none, user: _user());
      expect(noneRepo.saved, isEmpty);
    });

    testWidgets('a failed repair is quiet and not retried', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final (repo, _) = await _pump(
        tester,
        store,
        user: _user(avatarId: 'a30'),
        failUpdate: true,
      );
      expect(repo.saved, [expected]);
      expect(find.byType(SnackBar), findsNothing);
      expect(find.text(_en.avatarSaveFailed), findsNothing);

      store.emit(availableSnapshot(isTestStore: true));
      await _settle(tester);
      expect(repo.saved, [expected]);
      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('a failed save the player asked for still says so', (
      tester,
    ) async {
      final (repo, _) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        user: _user(avatarId: 'a02'),
        failUpdate: true,
      );
      await _openProfile(tester);
      await tester.tap(find.byKey(const Key('profile-avatar-edit')));
      await _advance(tester);
      await tester.tap(find.byKey(const Key('avatar-option-a05')));
      await _advance(tester);
      await tester.pump();

      expect(repo.saved, ['a05']);
      expect(find.text(_en.avatarSaveFailed), findsOneWidget);
    });
  });
}
