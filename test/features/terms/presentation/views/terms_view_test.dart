import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/support_contact.dart';
import 'package:guess_party/core/data/stored_usage_consent_service.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/terms/presentation/views/rules_view.dart';
import 'package:guess_party/features/terms/presentation/views/terms_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../helpers/contrast.dart';
import '../../../../helpers/critical_layout.dart';
import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/terms_fakes.dart';

const _agree = Key('terms-agree');
const _decline = Key('terms-decline');
const _usage = Key('terms-usage-switch');
const _declineBack = Key('terms-decline-back');
const _declineSignOut = Key('terms-decline-sign-out');
const _declineDelete = Key('terms-decline-delete');

const _sizes = [Size(320, 568), Size(390, 844), Size(412, 915)];

void main() {
  late FakeTermsService terms;
  late UsageConsentService usage;
  late _Home home;

  setUpAll(loadGameFonts);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    terms = FakeTermsService(TermsStatus.needed);
    usage = StoredUsageConsentService(await SharedPreferences.getInstance());
    home = _Home();
  });

  Future<void> pump(
    WidgetTester tester, {
    String? userId = 'u1',
    bool anonymous = false,
    Locale locale = const Locale('en'),
    bool light = false,
    double scale = 1,
    Size size = const Size(390, 844),
    String initial = '/',
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    tester.view.padding = const FakeViewPadding(top: 24);
    addTearDown(tester.view.reset);
    final session = _Session(userId, anonymous);
    final router = GoRouter(
      initialLocation: initial,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => TermsView(
            terms: terms,
            usageConsent: usage,
            session: session,
            homeRepository: home,
          ),
        ),
        GoRoute(path: AppRoutes.rules, builder: (_, _) => const RulesView()),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        locale: locale,
        theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  AppLocalizations l10n(WidgetTester tester) =>
      AppLocalizations.of(tester.element(find.byType(Scaffold).first));

  bool switchValue(WidgetTester tester) => tester
      .widget<Switch>(
        find.descendant(of: find.byKey(_usage), matching: find.byType(Switch)),
      )
      .value;

  group('the choice about usage data', () {
    testWidgets('is off when nobody was asked', (tester) async {
      await pump(tester);
      expect(switchValue(tester), isFalse);
    });

    testWidgets('keeps what Settings already said', (tester) async {
      await usage.choose(agreed: true);
      await pump(tester);
      expect(switchValue(tester), isTrue);
    });

    testWidgets('a declined choice shows off', (tester) async {
      await usage.choose(agreed: false);
      await pump(tester);
      expect(switchValue(tester), isFalse);
    });

    testWidgets('has a switch that screen readers can toggle', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      expect(
        tester.getSemantics(find.byKey(_usage)),
        matchesSemantics(
          label:
              'Help improve the game\nOptional: usage and crash reports, no chat or words',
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
  });

  group('agreeing', () {
    testWidgets('with the switch off saves the rules and a declined choice', (
      tester,
    ) async {
      await pump(tester);

      await tester.tap(find.byKey(_agree));
      await tester.pumpAndSettle();

      expect(terms.accepts, 1);
      expect(usage.current, UsageConsent.declined);
    });

    testWidgets('with the switch on saves both', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(_usage));
      await tester.pump();
      expect(switchValue(tester), isTrue);
      await tester.tap(find.byKey(_agree));
      await tester.pumpAndSettle();

      expect(terms.accepts, 1);
      expect(usage.current, UsageConsent.agreed);
    });

    testWidgets('touching the switch alone saves nothing', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(_usage));
      await tester.pump();

      expect(usage.current, UsageConsent.notAsked);
      expect(terms.accepts, 0);
    });
  });

  group('"I don\'t agree"', () {
    testWidgets('with an account offers back, sign out and delete', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();

      expect(find.byKey(_declineBack), findsOneWidget);
      expect(find.byKey(_declineSignOut), findsOneWidget);
      expect(find.byKey(_declineDelete), findsOneWidget);
      expect(find.text(l10n(tester).rulesDeclineBodyAccount), findsOneWidget);
    });

    testWidgets('without an account offers only the way back', (tester) async {
      await pump(tester, userId: null);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();

      expect(find.byKey(_declineBack), findsOneWidget);
      expect(find.byKey(_declineSignOut), findsNothing);
      expect(find.byKey(_declineDelete), findsNothing);
      final words = l10n(tester);
      expect(find.text(words.rulesDeclineBodyGuest), findsOneWidget);
      expect(
        words.rulesDeclineBodyGuest.toLowerCase(),
        isNot(contains('account')),
      );
    });

    testWidgets('the Arabic text without an account has no word for it', (
      tester,
    ) async {
      await pump(tester, userId: null, locale: const Locale('ar'));
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();

      expect(l10n(tester).rulesDeclineBodyGuest, isNot(contains('حساب')));
    });

    testWidgets('back to the rules closes the sheet and nothing else', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_declineBack));
      await tester.pumpAndSettle();

      expect(find.byKey(_declineBack), findsNothing);
      expect(find.byKey(_agree), findsOneWidget);
      expect(terms.accepts, 0);
      expect(home.signOuts, 0);
    });

    testWidgets('sign out uses the existing sign-out', (tester) async {
      await pump(tester);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(_declineSignOut));
      await tester.pumpAndSettle();

      expect(home.signOuts, 1);
      expect(terms.accepts, 0);
    });

    testWidgets('a guest is warned before signing out', (tester) async {
      await pump(tester, anonymous: true);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_declineSignOut));
      await tester.pumpAndSettle();
      expect(home.signOuts, 0);

      await tester.tap(find.text(l10n(tester).logoutAnyway));
      await tester.pumpAndSettle();

      expect(home.signOuts, 1);
    });

    testWidgets('a guest who wants to secure the account stays on the rules', (
      tester,
    ) async {
      await pump(tester, anonymous: true);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_declineSignOut));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('guest-logout-secure')));
      await tester.pumpAndSettle();

      expect(home.signOuts, 0);
      expect(find.byKey(_agree), findsOneWidget);
    });

    testWidgets('delete asks to confirm, and deletes only when confirmed', (
      tester,
    ) async {
      await pump(tester);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_declineDelete));
      await tester.pumpAndSettle();

      expect(find.text(l10n(tester).deleteAccountTitle), findsOneWidget);
      expect(home.deletes, 0);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text(l10n(tester).deleteAccount),
        ),
      );
      await tester.pumpAndSettle();

      expect(home.deletes, 1);
    });

    testWidgets('a failed sign-out stays on the page with a message', (
      tester,
    ) async {
      home.signOutFails = true;
      await pump(tester);
      await tester.tap(find.byKey(_decline));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(_declineSignOut));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byKey(_agree), findsOneWidget);
    });
  });

  group('the Android back button', () {
    testWidgets('asks the same question and does not leave', (tester) async {
      await pump(tester);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byKey(_declineBack), findsOneWidget);
      expect(terms.accepts, 0);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(_declineBack), findsNothing);
      expect(find.byKey(_agree), findsOneWidget);
    });
  });

  group('the full rules', () {
    testWidgets('open from the link and come back', (tester) async {
      await pump(tester);
      await tester.ensureVisible(find.byKey(const Key('terms-read-full')));
      await tester.tap(find.byKey(const Key('terms-read-full')));
      await tester.pumpAndSettle();

      expect(find.text(l10n(tester).rulesBannedTitle), findsOneWidget);
      expect(find.text(l10n(tester).rulesAgeBody), findsOneWidget);

      await tester.tap(find.byKey(const Key('rules-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(_agree), findsOneWidget);
    });

    testWidgets('the link is announced as a link', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester);
      await tester.ensureVisible(find.byKey(const Key('terms-read-full')));
      await tester.pump();

      expect(
        tester.getSemantics(find.byKey(const Key('terms-read-full'))),
        isSemantics(isLink: true, isButton: true),
      );
      handle.dispose();
    });

    testWidgets('opened alone, back leads to the start', (tester) async {
      await pump(tester, initial: AppRoutes.rules);
      await tester.tap(find.byKey(const Key('rules-back')));
      await tester.pumpAndSettle();
      expect(find.byKey(_agree), findsOneWidget);
    });
  });

  group('the support email', () {
    const email = Key('rules-email');
    late List<String> launched;
    late List<String> copied;
    late Object? launchResult;

    setUp(() {
      launched = [];
      copied = [];
      launchResult = true;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        const MethodChannel('plugins.flutter.io/url_launcher'),
        (call) async {
          launched.add((call.arguments as Map)['url'] as String);
          if (launchResult is Exception) throw launchResult!;
          return launchResult;
        },
      );
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied.add((call.arguments as Map)['text'] as String);
        }
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/url_launcher'),
          null,
        );
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });
    });

    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('shows in ${locale.languageCode}, left to right', (
        tester,
      ) async {
        await pump(tester, locale: locale, initial: AppRoutes.rules);
        await tester.ensureVisible(find.byKey(email));

        expect(find.text(supportEmail), findsOneWidget);
        expect(find.text(l10n(tester).rulesContactTitle), findsOneWidget);
        expect(find.text(l10n(tester).rulesContactBody), findsOneWidget);
        expect(
          Directionality.of(tester.element(find.text(supportEmail))),
          TextDirection.ltr,
        );
        expect(tester.getSize(find.byKey(email)).height, greaterThan(44));
      });
    }

    testWidgets('is announced as a link', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, initial: AppRoutes.rules);
      await tester.ensureVisible(find.byKey(email));
      await tester.pump();

      expect(
        tester.getSemantics(find.byKey(email)),
        isSemantics(isLink: true, isButton: true),
      );
      handle.dispose();
    });

    testWidgets('opens the mail app with the address', (tester) async {
      await pump(tester, initial: AppRoutes.rules);
      await tester.ensureVisible(find.byKey(email));
      await tester.tap(find.byKey(email));
      await tester.pumpAndSettle();

      expect(launched, ['mailto:$supportEmail']);
      expect(copied, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
    });

    for (final failure in <Object?>[false, PlatformException(code: 'x')]) {
      testWidgets(
        'copies it when opening ${failure is bool ? 'says no' : 'throws'}',
        (tester) async {
          launchResult = failure;
          await pump(tester, initial: AppRoutes.rules);
          await tester.ensureVisible(find.byKey(email));
          await tester.tap(find.byKey(email));
          await tester.pumpAndSettle();

          expect(copied, [supportEmail]);
          expect(find.text('Email copied'), findsOneWidget);
        },
      );
    }

    testWidgets('fits a small phone at text scale 2', (tester) async {
      await pump(
        tester,
        size: _sizes.first,
        scale: 2,
        initial: AppRoutes.rules,
      );
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -4000),
      );
      await tester.pumpAndSettle();

      await expectReachableAction(tester, find.byKey(email), _sizes.first);
    });

    testWidgets('has readable colours in both themes', (tester) async {
      for (final light in const [false, true]) {
        await pump(tester, light: light, initial: AppRoutes.rules);
        final colors = AppColors.of(
          tester.element(find.byType(Scaffold).first),
        );
        final background = light ? colors.background : CrewSceneColors.nightSky;
        final link = tester.widget<Text>(find.text(supportEmail)).style!.color!;
        expect(contrastOf(link, background), greaterThan(4.5));
      }
    });
  });

  group('text stays readable', () {
    testWidgets('in the light theme', (tester) async {
      await pump(tester, light: true);
      final colors = AppColors.of(tester.element(find.byType(Scaffold).first));

      expect(contrastOf(colors.textMuted, colors.background), greaterThan(4.5));
      expect(contrastOf(colors.textPrimary, colors.surface), greaterThan(4.5));
      expect(
        contrastOf(AppColors.buttonPrimaryEdge, colors.background),
        greaterThan(4.5),
      );
      expect(
        contrastOf(AppColors.secondaryLight, AppColors.stageTalk),
        greaterThan(4.5),
      );
      expect(
        contrastOf(AppColors.settingsDangerLight, colors.surface),
        greaterThan(4.5),
      );
    });

    testWidgets('in the dark theme', (tester) async {
      await pump(tester);
      final colors = AppColors.of(tester.element(find.byType(Scaffold).first));

      expect(contrastOf(colors.textMuted, colors.background), greaterThan(4.5));
      expect(
        contrastOf(AppColors.rewardGold, colors.background),
        greaterThan(4.5),
      );
      expect(
        contrastOf(AppColors.imposterCardIcon, colors.surface),
        greaterThan(4.5),
      );
    });
  });

  group('layout never overflows and the buttons stay reachable', () {
    for (final size in _sizes) {
      for (final scale in const [1.0, 1.3, 2.0]) {
        for (final locale in const [Locale('en'), Locale('ar')]) {
          for (final light in const [false, true]) {
            // Both themes at the small phone, where it matters most.
            if (light && size != _sizes.first) continue;
            final name =
                '$size x$scale ${locale.languageCode} ${light ? 'light' : 'dark'}';

            testWidgets('rules page $name', (tester) async {
              await pump(
                tester,
                size: size,
                scale: scale,
                locale: locale,
                light: light,
              );
              await expectReachableAction(tester, find.byKey(_agree), size);
              await expectReachableAction(tester, find.byKey(_decline), size);
              await expectReachableAction(tester, find.byKey(_usage), size);
              await expectReachableAction(
                tester,
                find.byKey(const Key('terms-read-full')),
                size,
              );
            });

            testWidgets('decline sheet $name', (tester) async {
              await pump(
                tester,
                size: size,
                scale: scale,
                locale: locale,
                light: light,
              );
              await tester.ensureVisible(find.byKey(_decline));
              await tester.pump();
              await tester.tap(find.byKey(_decline));
              await tester.pumpAndSettle();
              await expectReachableAction(
                tester,
                find.byKey(_declineBack),
                size,
              );
              await expectReachableAction(
                tester,
                find.byKey(_declineSignOut),
                size,
              );
              await expectReachableAction(
                tester,
                find.byKey(_declineDelete),
                size,
              );
            });

            testWidgets('full rules $name', (tester) async {
              await pump(
                tester,
                size: size,
                scale: scale,
                locale: locale,
                light: light,
                initial: AppRoutes.rules,
              );
              await expectReachableAction(
                tester,
                find.byKey(const Key('rules-back')),
                size,
              );
              await tester.drag(
                find.byType(SingleChildScrollView),
                const Offset(0, -4000),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
            });
          }
        }
      }
    }
  });
}

class _Session extends Fake implements AuthSessionService {
  _Session(this.currentUserId, this.isAnonymous);

  @override
  final String? currentUserId;

  @override
  final bool isAnonymous;
}

class _Home implements HomeRepository {
  int signOuts = 0;
  int deletes = 0;
  bool signOutFails = false;

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, void>> signOut() async {
    signOuts++;
    return signOutFails
        ? const Left(ServerFailure('Failed to sign out'))
        : const Right(null);
  }

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    deletes++;
    return const Right(null);
  }
}
