import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/data/stored_usage_consent_service.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/presentation/views/settings_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/game_ui_helpers.dart';
import 'settings_test_fixtures.dart';

const _row = Key('settings-usage-data');

void main() {
  setUpAll(loadGameFonts);
  setUp(mockSettingsPlatform);

  Future<void> pump(
    WidgetTester tester,
    UsageConsentService? consent, {
    Locale locale = const Locale('en'),
    double scale = 1,
  }) async {
    tester.view.physicalSize = const Size(360, 1600);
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
          builder: (_, _) => SettingsView(
            themeCubit: themeCubit,
            localeCubit: localeCubit,
            config: settingsInternalConfig,
            homeRepository: FakeHomeRepository(fullUser),
            usageConsent: consent,
          ),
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
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<StoredUsageConsentService> service() async =>
      StoredUsageConsentService(await SharedPreferences.getInstance());

  bool switchOn(WidgetTester tester) => tester
      .widget<Switch>(
        find.descendant(of: find.byKey(_row), matching: find.byType(Switch)),
      )
      .value;

  testWidgets('shows the real state and applies a tap at once', (tester) async {
    final consent = await service();
    await pump(tester, consent);
    await tester.ensureVisible(find.byKey(_row));

    expect(find.text('Help improve the game'), findsOneWidget);
    expect(
      find.text('Send usage and crash reports. No chat or words.'),
      findsOneWidget,
    );
    expect(switchOn(tester), isFalse);

    await tester.tap(find.byKey(_row));
    await tester.pumpAndSettle();
    expect(consent.agreed, isTrue);
    expect(switchOn(tester), isTrue);

    await tester.tap(find.byKey(_row));
    await tester.pumpAndSettle();
    expect(consent.current, UsageConsent.declined);
    expect(switchOn(tester), isFalse);
  });

  testWidgets('follows a change made elsewhere', (tester) async {
    final consent = await service();
    await pump(tester, consent);
    await tester.ensureVisible(find.byKey(_row));

    await consent.choose(agreed: true);
    await tester.pumpAndSettle();

    expect(switchOn(tester), isTrue);
  });

  testWidgets('reads the saved choice when opened', (tester) async {
    SharedPreferences.setMockInitialValues({
      StoredUsageConsentService.key: 'agreed',
    });
    await pump(tester, await service());
    await tester.ensureVisible(find.byKey(_row));

    expect(switchOn(tester), isTrue);
  });

  testWidgets('has no row without a consent service', (tester) async {
    await pump(tester, null);

    expect(find.byKey(_row), findsNothing);
  });

  for (final (locale, title, subtitle) in [
    (
      const Locale('en'),
      AppLocalizationsEn().usageDataTitle,
      AppLocalizationsEn().usageDataSubtitle,
    ),
    (
      const Locale('ar'),
      AppLocalizationsAr().usageDataTitle,
      AppLocalizationsAr().usageDataSubtitle,
    ),
  ]) {
    testWidgets('fits at large text in ${locale.languageCode}', (tester) async {
      await pump(tester, await service(), locale: locale, scale: 2);
      await tester.ensureVisible(find.byKey(_row));

      expect(find.text(title), findsOneWidget);
      expect(find.text(subtitle), findsOneWidget);
      expect(tester.takeException(), isNull);
      final box = tester.getRect(find.byKey(_row));
      expect(box.left, greaterThanOrEqualTo(0));
      expect(box.right, lessThanOrEqualTo(360));
    });
  }

  testWidgets('says on or off to a screen reader', (tester) async {
    final handle = tester.ensureSemantics();
    final consent = await service();
    await pump(tester, consent);
    await tester.ensureVisible(find.byKey(_row));

    expect(
      tester.getSemantics(find.byKey(_row)),
      matchesSemantics(
        label:
            'Help improve the game\nSend usage and crash reports. No chat or words.',
        isButton: true,
        hasToggledState: true,
        isToggled: false,
        hasTapAction: true,
        hasFocusAction: true,
        isFocusable: true,
      ),
    );
    handle.dispose();
  });
}
