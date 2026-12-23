import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/views/settings_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../store/fake_store_service.dart';

final _en = AppLocalizationsEn();
final _ar = AppLocalizationsAr();

class _Consent implements AdConsentService {
  _Consent({this.required = false});

  final bool required;
  int shown = 0;

  @override
  Future<bool> gather() async => true;

  @override
  Future<bool> privacyOptionsRequired() async => required;

  @override
  Future<void> showPrivacyOptions() async => shown++;
}

class _Repo implements HomeRepository {
  @override
  Future<Either<Failure, void>> deleteAccount() async =>
      const Right<Failure, void>(null);

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) async =>
      const Right<Failure, void>(null);

  @override
  Future<Either<Failure, void>> signOut() => throw UnimplementedError();
}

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

Future<void> _pump(
  WidgetTester tester,
  FakeStoreService store,
  _Consent consent, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(400, 1400),
  List<Object?>? pushed,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final themeCubit = ThemeCubit();
  final localeCubit = LocaleCubit();
  addTearDown(themeCubit.close);
  addTearDown(localeCubit.close);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => SettingsView(
          themeCubit: themeCubit,
          localeCubit: localeCubit,
          config: _config,
          homeRepository: _Repo(),
          storeService: store,
          adConsent: consent,
        ),
      ),
      GoRoute(
        path: AppRoutes.store,
        builder: (_, state) {
          pushed?.add(state.extra);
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
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadGameFonts);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PackageInfo.setMockInitialValues(
      appName: 'Guess Party',
      packageName: 'com.youssefshawky.guessparty',
      version: '1.0.0',
      buildNumber: '1',
      buildSignature: '',
      installerStore: null,
    );
  });

  testWidgets('the Store tile opens the store from settings', (tester) async {
    final pushed = <Object?>[];
    await _pump(
      tester,
      FakeStoreService(availableSnapshot()),
      _Consent(),
      pushed: pushed,
    );
    expect(find.byKey(const Key('settings-store')), findsOneWidget);
    expect(find.byKey(const Key('settings-ad-privacy')), findsNothing);

    await tester.tap(find.byKey(const Key('settings-store')));
    await tester.pumpAndSettle();
    expect(find.text('page:store'), findsOneWidget);
    expect(pushed, [StoreSource.settings]);
  });

  testWidgets('no Store tile when the store is down and nothing is owned', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeStoreService(
        const StoreSnapshot(
          availability: StoreAvailability.unavailable,
          ownership: OwnershipStatus.cached,
        ),
      ),
      _Consent(),
    );
    expect(find.byKey(const Key('settings-store')), findsNothing);
    expect(find.text(_en.storeTitle), findsNothing);
  });

  testWidgets('a down store with owned things still shows the tile', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeStoreService(
        const StoreSnapshot(
          availability: StoreAvailability.unavailable,
          ownership: OwnershipStatus.cached,
          owned: {StoreProduct.removeAds},
        ),
      ),
      _Consent(),
    );
    expect(find.byKey(const Key('settings-store')), findsOneWidget);
  });

  testWidgets('the tile follows the store when it comes up', (tester) async {
    final store = FakeStoreService(
      const StoreSnapshot(
        availability: StoreAvailability.unavailable,
        ownership: OwnershipStatus.cached,
      ),
    );
    await _pump(tester, store, _Consent());
    expect(find.byKey(const Key('settings-store')), findsNothing);

    store.emit(availableSnapshot());
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings-store')), findsOneWidget);
  });

  testWidgets('Ad privacy choices show only when required, and open it', (
    tester,
  ) async {
    final consent = _Consent(required: true);
    await _pump(tester, FakeStoreService(availableSnapshot()), consent);
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-ad-privacy')),
      200,
    );
    expect(find.text(_en.adPrivacyChoices), findsOneWidget);
    await tester.tap(find.byKey(const Key('settings-ad-privacy')));
    await tester.pumpAndSettle();
    expect(consent.shown, 1);
  });

  testWidgets('not required: no tile, and consent is never opened', (
    tester,
  ) async {
    final consent = _Consent();
    await _pump(tester, FakeStoreService(availableSnapshot()), consent);
    expect(find.byKey(const Key('settings-ad-privacy')), findsNothing);
    expect(consent.shown, 0);
  });

  testWidgets('the privacy tile stands alone when the store is hidden', (
    tester,
  ) async {
    await _pump(
      tester,
      FakeStoreService(
        const StoreSnapshot(
          availability: StoreAvailability.unavailable,
          ownership: OwnershipStatus.cached,
        ),
      ),
      _Consent(required: true),
    );
    expect(find.byKey(const Key('settings-store')), findsNothing);
    // No Store section for it: it lives under About.
    expect(find.text(_en.storeTitle), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings-ad-privacy')),
      200,
    );
    expect(find.byKey(const Key('settings-ad-privacy')), findsOneWidget);
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('no overflow at 320x640 text 1.3 ($locale)', (tester) async {
      await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        _Consent(required: true),
        locale: Locale(locale),
        textScale: 1.3,
        size: const Size(320, 640),
      );
      await tester.scrollUntilVisible(
        find.byKey(const Key('settings-ad-privacy')),
        200,
      );
      expect(find.byKey(const Key('settings-store')), findsOneWidget);
      expect(find.byKey(const Key('settings-ad-privacy')), findsOneWidget);
      expect(
        find.text(locale == 'en' ? _en.storeTitle : _ar.storeTitle),
        findsWidgets,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
