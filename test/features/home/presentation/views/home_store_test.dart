import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/stats_fakes.dart';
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

  final bool failUpdate;
  final saved = <String>[];

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) async {
    saved.add(avatarId);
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

Future<(_Repo, _Pushed)> _pump(
  WidgetTester tester,
  FakeStoreService store, {
  UserInfo? user,
  bool failUpdate = false,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 1600),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final u = user ?? _user();
  final repo = _Repo(u, failUpdate: failUpdate);
  final fakeStore = FakeBadgeSummaryStore();
  final summary = BadgeSummaryCubit(
    repository: FakeStatsRepository(statsFailure),
    store: fakeStore,
    userId: u.id,
  );
  final home = HomeCubit(repository: repo);
  addTearDown(summary.close);
  addTearDown(home.close);
  final pushed = _Pushed();

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: home..loadUserInfo()),
            BlocProvider.value(value: summary..load()),
          ],
          child: HomeView(
            config: _config,
            bannerStore: fakeStore,
            storeService: store,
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
    testWidgets('a locked avatar closes the picker and opens the store', (
      tester,
    ) async {
      final (repo, pushed) = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        user: _user(avatarId: 'a02'),
      );
      await _openProfile(tester);
      await tester.tap(find.byKey(const Key('profile-avatar-edit')));
      await _advance(tester);

      final locked = find.byKey(const Key('avatar-option-a25'));
      await tester.scrollUntilVisible(
        locked,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(locked);
      await tester.pump();
      await tester.tap(locked);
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
