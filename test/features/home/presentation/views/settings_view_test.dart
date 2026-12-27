import '../../../../helpers/critical_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/presentation/views/settings_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/blue_stage.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';
import 'settings_test_fixtures.dart';

const _account = Key('settings-account-card');
const _secure = Key('settings-secure');
const _delete = Key('settings-delete-account');
const _back = Key('page-header-back');

void main() {
  late ThemeCubit themeCubit;
  late LocaleCubit localeCubit;

  setUpAll(loadGameFonts);

  setUp(() {
    mockSettingsPlatform();
    themeCubit = ThemeCubit();
    localeCubit = LocaleCubit();
  });

  tearDown(() async {
    await themeCubit.close();
    await localeCubit.close();
  });

  Future<void> pump(
    WidgetTester tester, {
    _Session? session,
    bool light = false,
    Locale? locale,
    double scale = 1,
    Size size = const Size(360, 800),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);
    if (locale != null) await localeCubit.setLocale(locale);

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => SettingsView(
            themeCubit: themeCubit,
            localeCubit: localeCubit,
            config: settingsInternalConfig,
            homeRepository: FakeHomeRepository(fullUser),
            session: session,
          ),
        ),
        GoRoute(
          path: AppRoutes.accountUpgrade,
          builder: (_, _) => const Scaffold(body: Text('Upgrade page')),
        ),
        GoRoute(
          path: AppRoutes.rules,
          builder: (_, _) => const Scaffold(body: Text('Rules page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      BlocBuilder<LocaleCubit, Locale?>(
        bloc: localeCubit,
        builder: (context, locale) => MaterialApp.router(
          routerConfig: router,
          locale: locale,
          theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: true,
            ),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      await pump(
        tester,
        locale: locale,
        scale: scale,
        size: size,
        session: _Session(needsPassword: true, currentUsername: wideName),
      );
      await expectReachableAction(tester, find.byKey(_secure), size);
    });
  }

  testWidgets('always opens the full rules, beside the privacy policy', (
    tester,
  ) async {
    await pump(tester);
    const rules = Key('settings-rules');
    await tester.ensureVisible(find.byKey(rules));
    await tester.pump();

    expect(find.text('Playing rules'), findsOneWidget);
    expect(find.text('Privacy'), findsOneWidget);
    await tester.tap(find.byKey(rules));
    await tester.pumpAndSettle();

    expect(find.text('Rules page'), findsOneWidget);
  });

  testWidgets('shows language and confirms deletion in Arabic', (tester) async {
    await pump(tester);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('View on GitHub'), findsNothing);
    expect(find.text('Check out the source code'), findsNothing);

    await localeCubit.setLocale(const Locale('ar'));
    await tester.pumpAndSettle();
    expect(find.text('الإعدادات'), findsOneWidget);
    await tester.ensureVisible(find.byKey(_delete));
    await tester.tap(find.byKey(_delete));
    await tester.pumpAndSettle();
    expect(find.text('تمسح حسابك؟'), findsOneWidget);
    expect(find.text('إلغاء'), findsOneWidget);
  });

  testWidgets(
    'guest stage shows the fallback avatar and refreshes after secure',
    (tester) async {
      final session = _Session(isAnonymous: true);
      await pump(tester, session: session);

      final avatar = tester.widget<PlayerAvatar>(find.byType(PlayerAvatar));
      expect(avatar.avatarId, AvatarCatalog.resolve(null, seed: 'player'));
      expect(avatar.size, 60);
      expect(find.text('Guest account'), findsOneWidget);
      expect(find.text(session.currentEmail), findsNothing);
      expect(
        tester.getSize(find.byKey(_secure)).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(find.byKey(_back)).height,
        greaterThanOrEqualTo(48),
      );
      expect(tester.getTopLeft(find.byType(BlueStage)).dy, 0);
      expect(
        tester.getRect(find.byKey(_account)).bottom,
        tester.getRect(find.byType(BlueStage)).bottom - 16,
      );

      await tester.tap(find.byKey(_secure));
      await tester.pumpAndSettle();
      final upgrade = find.text('Upgrade page');
      expect(upgrade, findsOneWidget);
      session.isAnonymous = false;
      GoRouter.of(tester.element(upgrade)).pop();
      await tester.pumpAndSettle();
      expect(find.byKey(_secure), findsNothing);
      expect(find.text(session.currentEmail), findsOneWidget);
    },
  );

  for (final (label, session, canSecure, showsEmail) in [
    ('secured', _Session(), false, true),
    ('needs password', _Session(needsPassword: true), true, true),
    ('legacy', _Session(isLegacyAccount: true), true, false),
    ('signed out', _Session(currentUserId: null), false, false),
    ('no session', null, false, false),
  ]) {
    testWidgets('$label stage', (tester) async {
      await pump(tester, session: session);
      expect(find.byKey(_back), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(
        find.byKey(_account),
        session?.currentUserId != null ? findsOneWidget : findsNothing,
      );
      expect(find.byKey(_secure), canSecure ? findsOneWidget : findsNothing);
      expect(
        find.text('player@example.com'),
        showsEmail ? findsOneWidget : findsNothing,
      );
    });
  }

  testWidgets('light status icons follow the stage as the page scrolls', (
    tester,
  ) async {
    await pump(
      tester,
      light: true,
      size: const Size(360, 340),
      session: _Session(),
    );
    Brightness? statusIcons() => tester.binding.renderViews.single.debugLayer!
        .find<SystemUiOverlayStyle>(const Offset(180, 12))
        ?.statusBarIconBrightness;
    final stage = find.byType(BlueStage);
    expect(statusIcons(), Brightness.light);
    await tester.ensureVisible(find.byKey(_delete));
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(stage).dy, lessThan(12));
    expect(statusIcons(), Brightness.dark);
    await tester.ensureVisible(find.byKey(_back));
    await tester.pumpAndSettle();
    expect(statusIcons(), Brightness.light);
  });

  for (final language in ['ar', 'en']) {
    for (final light in [false, true]) {
      testWidgets('320 px at 200 percent ($language, light=$light)', (
        tester,
      ) async {
        await pump(
          tester,
          locale: Locale(language),
          light: light,
          scale: 2,
          size: const Size(320, 640),
          session: _Session(
            needsPassword: true,
            currentUsername: 'A very long display name for the settings page',
            currentEmail: 'a-very-long-email-address@example.com',
          ),
        );
        expect(find.byKey(_secure), findsOneWidget);
        expect(
          tester.getTopLeft(find.byKey(_secure)).dy,
          greaterThan(tester.getBottomLeft(find.byType(PlayerAvatar)).dy),
        );
        final l10n = AppLocalizations.of(tester.element(find.byKey(_back)));
        await tester.ensureVisible(find.text(l10n.language));
        expect(find.text(l10n.language), findsOneWidget);
        await tester.ensureVisible(find.byKey(_delete));
        expect(find.byKey(_delete).hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}

class _Session extends Fake implements AuthSessionService {
  _Session({
    this.currentUserId = 'player',
    this.currentUsername = 'Shawky',
    this.currentEmail = 'player@example.com',
    this.isAnonymous = false,
    this.isLegacyAccount = false,
    this.needsPassword = false,
  });

  @override
  final String? currentUserId;
  @override
  final String currentUsername;
  @override
  final String currentEmail;
  @override
  bool isAnonymous;
  @override
  final bool isLegacyAccount;
  @override
  final bool needsPassword;
}
