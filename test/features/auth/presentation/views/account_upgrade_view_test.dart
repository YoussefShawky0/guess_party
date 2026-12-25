import '../../../../helpers/critical_layout.dart';

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show FontLoader;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_state.dart';
import 'package:guess_party/features/auth/presentation/views/account_upgrade_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';

import '../../../../helpers/game_ui_helpers.dart';

class _FakeSession implements AuthSessionService {
  _FakeSession({
    this.isAnonymous = true,
    this.currentEmail,
    this.needsPassword = false,
  });

  /// The email link was opened: only the password is missing.
  @override
  bool needsPassword;

  @override
  bool isAnonymous;
  @override
  bool get isLegacyAccount => false;
  @override
  final String? currentEmail;
  @override
  String get currentUsername => 'Sam';

  @override
  String? get currentUserId => 'u1';
  @override
  bool get isEmailVerified => false;
  @override
  bool get hasPasswordRecoverySession => false;
  @override
  Stream<String?> get userIdChanges => const Stream.empty();
  @override
  Stream<AuthLifecycleEvent> get lifecycleEvents => const Stream.empty();
  @override
  Future<void> signOut() async {}
  @override
  void consumePasswordRecoverySession() {}
}

/// Records the calls and lets the test decide what the cubit emits. A call
/// goes to [AuthLoading] like the real cubit and stays there until the test
/// emits something else.
class _FakeAuthCubit extends Cubit<AuthState> implements AuthCubit {
  _FakeAuthCubit() : super(AuthInitial());

  final upgrades = <({String email, String name})>[];
  final passwords = <String>[];

  @override
  Future<void> beginAccountUpgrade(String email, String displayName) async {
    upgrades.add((email: email, name: displayName));
    emit(AuthLoading());
  }

  @override
  Future<void> setVerifiedAccountPassword(String password) async {
    passwords.add(password);
    emit(AuthLoading());
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _en = Locale('en');
const _ar = Locale('ar');

AppLocalizations _l10n(Locale locale) =>
    locale == _ar ? AppLocalizationsAr() : AppLocalizationsEn();

/// Shows the view as `/upgrade`, pushed from `/` so it can pop; `/home` is a
/// plain marker page.
Future<void> _pump(
  WidgetTester tester, {
  required _FakeAuthCubit cubit,
  _FakeSession? session,
  Locale locale = _en,
  bool dark = true,
  double textScale = 1,
  double keyboard = 0,
  bool disableAnimations = false,
  Future<String?> Function()? loadAvatarId,
  bool canPop = true,
}) async {
  final router = GoRouter(
    initialLocation: canPop ? '/' : '/upgrade',
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: Text('root-page')),
      ),
      GoRoute(
        path: '/home',
        builder: (_, _) => const Scaffold(body: Text('home-page')),
      ),
      GoRoute(
        path: '/upgrade',
        builder: (_, _) => BlocProvider<AuthCubit>.value(
          value: cubit,
          child: AccountUpgradeView(
            session: session ?? _FakeSession(),
            loadAvatarId: loadAvatarId,
          ),
        ),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp.router(
        routerConfig: router,
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale),
            disableAnimations: disableAnimations,
            viewInsets: EdgeInsets.only(bottom: keyboard),
          ),
          child: child!,
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  if (canPop) {
    unawaited(router.push('/upgrade'));
    await tester.pumpAndSettle();
  }
}

/// Emits and lets the bloc stream deliver it, then builds one frame.
Future<void> _emit(
  WidgetTester tester,
  _FakeAuthCubit cubit,
  AuthState s,
) async {
  cubit.emit(s);
  await tester.idle();
  await tester.pump();
}

/// Flutter tests draw a font that is not loaded as 1 em wide blocks, about
/// twice as wide as the real body font. This file measures in Roboto, which
/// the Flutter SDK ships; the case of its file name differs between systems.
Future<void> _loadBodyFont() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
  final names = fonts.existsSync() ? fonts.listSync() : <FileSystemEntity>[];
  final file = names.whereType<File>().firstWhere(
    (f) => f.path.toLowerCase().endsWith('roboto-regular.ttf'),
    orElse: () => fail('Roboto not found in ${fonts.path}: $names'),
  );
  final bytes = file.readAsBytesSync();
  await (FontLoader(
    'Roboto',
  )..addFont(Future.value(ByteData.view(bytes.buffer)))).load();
}

void _size(WidgetTester tester, double w, double h) {
  tester.view.physicalSize = Size(w, h);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Finder _field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(EditableText),
);

Future<void> _type(WidgetTester tester, String key, String text) async {
  await tester.enterText(_field(key), text);
  await tester.pump();
}

Future<void> _tap(WidgetTester tester, String key) async {
  final finder = find.byKey(Key(key));
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

Future<void> _sendLink(WidgetTester tester, String email) async {
  await _type(tester, 'account-upgrade-email', email);
  await _tap(tester, 'account-upgrade-send');
}

Future<void> _toPasswordStep(
  WidgetTester tester,
  _FakeAuthCubit cubit, {
  String email = 'sam@example.com',
}) async {
  await _sendLink(tester, email);
  cubit.emit(const AuthUpgradePending('u1'));
  await tester.pumpAndSettle();
}

void main() {
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      _size(tester, size.width, size.height);
      final cubit = _FakeAuthCubit();
      await _pump(tester, cubit: cubit, locale: locale, textScale: scale);
      await _type(tester, 'account-upgrade-name', wideName);
      await expectReachableAction(
        tester,
        find.byKey(const Key('account-upgrade-send')),
        size,
      );
      await _toPasswordStep(tester, cubit);
      await expectReachableAction(
        tester,
        find.byKey(const Key('account-upgrade-finish')),
        size,
      );
    });
  }

  setUpAll(() async {
    await loadGameFonts();
    await _loadBodyFont();
  });

  for (final locale in [_en, _ar]) {
    final t = _l10n(locale);
    final lang = locale.languageCode;

    group('[$lang]', () {
      testWidgets('step 1 shows hero, benefits, step indicator and fields', (
        tester,
      ) async {
        _size(tester, 360, 740);
        await _pump(tester, cubit: _FakeAuthCubit(), locale: locale);
        expect(find.text(t.secureYourAccount), findsOneWidget);
        expect(find.text(t.secureHeroTitle), findsOneWidget);
        expect(find.text(t.secureHeroBody), findsOneWidget);
        expect(find.text(t.secureKeepsStats), findsOneWidget);
        expect(find.text(t.secureKeepsFriends), findsOneWidget);
        expect(find.text(t.secureKeepsAccess), findsOneWidget);
        expect(find.text(t.secureStepEmail), findsOneWidget);
        expect(find.text(t.secureStepPassword), findsOneWidget);
        expect(find.bySemanticsLabel(t.secureStepProgress(1)), findsOneWidget);
        expect(find.text(t.secureNameLabel), findsOneWidget);
        expect(find.text(t.secureEmailLabel), findsOneWidget);
        expect(find.text(t.secureSendLink), findsOneWidget);
        expect(find.byKey(const Key('account-upgrade-badge')), findsOneWidget);
        // The name starts as the current one.
        expect(
          tester
              .widget<EditableText>(_field('account-upgrade-name'))
              .controller
              .text,
          'Sam',
        );
      });

      testWidgets('step 1 fits a 360x740 phone at scale 1 without scrolling', (
        tester,
      ) async {
        _size(tester, 360, 740);
        await _pump(tester, cubit: _FakeAuthCubit(), locale: locale);
        final scroll = tester.state<ScrollableState>(
          find
              .descendant(
                of: find.byKey(const Key('account-upgrade-scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(scroll.position.maxScrollExtent, 0);
      });

      testWidgets('field errors are in the app language and go live', (
        tester,
      ) async {
        _size(tester, 360, 740);
        await _pump(tester, cubit: _FakeAuthCubit(), locale: locale);
        await _type(tester, 'account-upgrade-name', '');
        await _tap(tester, 'account-upgrade-send');
        expect(find.text(t.secureErrorNameEmpty), findsOneWidget);
        expect(find.text(t.secureErrorEmailEmpty), findsOneWidget);

        // After the first failed submit the errors follow the typing.
        await _type(tester, 'account-upgrade-name', 'a');
        expect(find.text(t.secureErrorNameEmpty), findsNothing);
        expect(find.text(t.secureErrorNameLength), findsOneWidget);
        await _type(tester, 'account-upgrade-name', 'no good!');
        expect(find.text(t.secureErrorNameInvalid), findsOneWidget);
        await _type(tester, 'account-upgrade-email', 'nope');
        expect(find.text(t.secureErrorEmailInvalid), findsOneWidget);
        await _type(tester, 'account-upgrade-email', 'ok@example.com');
        expect(find.text(t.secureErrorEmailInvalid), findsNothing);
      });

      testWidgets('errors do not show before the first submit', (tester) async {
        _size(tester, 360, 740);
        await _pump(tester, cubit: _FakeAuthCubit(), locale: locale);
        await _type(tester, 'account-upgrade-email', 'nope');
        expect(find.text(t.secureErrorEmailInvalid), findsNothing);
      });

      testWidgets('password errors are in the app language', (tester) async {
        _size(tester, 360, 740);
        final cubit = _FakeAuthCubit();
        await _pump(tester, cubit: cubit, locale: locale);
        await _toPasswordStep(tester, cubit);
        await _tap(tester, 'account-upgrade-finish');
        expect(find.text(t.secureErrorPasswordEmpty), findsOneWidget);
        await _type(tester, 'account-upgrade-password', 'short');
        expect(find.text(t.secureErrorPasswordLength), findsOneWidget);
        expect(cubit.passwords, isEmpty);
      });

      testWidgets('step 2 shows inbox text, email pill and password field', (
        tester,
      ) async {
        _size(tester, 360, 740);
        final cubit = _FakeAuthCubit();
        await _pump(tester, cubit: cubit, locale: locale);
        await _toPasswordStep(tester, cubit, email: '  sam@example.com ');
        expect(find.text(t.secureCheckInboxTitle), findsOneWidget);
        expect(find.text(t.secureCheckInboxBody), findsOneWidget);
        expect(find.text('sam@example.com'), findsOneWidget);
        expect(find.text(t.secureCheckInboxNext), findsOneWidget);
        expect(find.text(t.securePasswordHint), findsOneWidget);
        expect(find.text(t.secureFinish), findsOneWidget);
        expect(find.text(t.secureChangeEmail), findsOneWidget);
        expect(find.bySemanticsLabel(t.secureStepProgress(2)), findsOneWidget);
        // Benefits are not repeated.
        expect(find.text(t.secureKeepsStats), findsNothing);
        expect(find.text(t.secureSendLink), findsNothing);
        // The pill is left-to-right.
        final pill = find.descendant(
          of: find.byKey(const Key('account-upgrade-email-pill')),
          matching: find.byType(Directionality),
        );
        expect(
          tester.widget<Directionality>(pill.first).textDirection,
          TextDirection.ltr,
        );
      });

      testWidgets('done state after the password is set', (tester) async {
        _size(tester, 360, 740);
        final cubit = _FakeAuthCubit();
        await _pump(tester, cubit: cubit, locale: locale);
        await _toPasswordStep(tester, cubit);
        await _type(tester, 'account-upgrade-password', 'password123');
        await _tap(tester, 'account-upgrade-finish');
        expect(cubit.passwords, ['password123']);
        cubit.emit(const AuthMessage(AppErrorCode.accountUpgradeComplete));
        await tester.pumpAndSettle();
        expect(find.text(t.secureDoneTitle), findsOneWidget);
        expect(find.text(t.secureDoneBody), findsOneWidget);
        expect(find.text('sam@example.com'), findsOneWidget);
        expect(find.text(t.secureDoneButton), findsOneWidget);
        expect(find.byType(SnackBar), findsNothing);
        expect(
          find.byKey(const Key('account-upgrade-badge-done')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('account-upgrade-badge')), findsNothing);
        expect(find.byType(TextField), findsNothing);
      });
    });
  }

  testWidgets('mistyped email -> change -> send again uses the new address', (
    tester,
  ) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    await _type(tester, 'account-upgrade-name', 'Omar');
    await _toPasswordStep(tester, cubit, email: 'wrong@exmaple.com');
    expect(find.text('wrong@exmaple.com'), findsOneWidget);

    await _tap(tester, 'account-upgrade-change-email');
    // Back on step 1 with name and email kept.
    expect(find.text(AppLocalizationsEn().secureSendLink), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(_field('account-upgrade-name'))
          .controller
          .text,
      'Omar',
    );
    expect(
      tester
          .widget<EditableText>(_field('account-upgrade-email'))
          .controller
          .text,
      'wrong@exmaple.com',
    );

    cubit.emit(AuthInitial());
    await _sendLink(tester, 'right@example.com');
    expect(cubit.upgrades.map((c) => c.email), [
      'wrong@exmaple.com',
      'right@example.com',
    ]);
    expect(cubit.upgrades.last.name, 'Omar');
    cubit.emit(const AuthUpgradePending('u1'));
    await tester.pumpAndSettle();
    expect(find.text('right@example.com'), findsOneWidget);
  });

  testWidgets('an error on step 2 keeps step 2 and the password', (
    tester,
  ) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    await _toPasswordStep(tester, cubit);
    await _type(tester, 'account-upgrade-password', 'password123');
    await _tap(tester, 'account-upgrade-finish');
    await _emit(tester, cubit, const AuthError(AppErrorCode.network));
    await tester.pump(const Duration(milliseconds: 300));
    final l10n = AppLocalizationsEn();
    expect(
      find.text(localizedErrorMessage(l10n, AppErrorCode.network)),
      findsOneWidget,
    );
    expect(find.text(l10n.secureFinish), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(_field('account-upgrade-password'))
          .controller
          .text,
      'password123',
    );
    // The button works again.
    await tester.pumpAndSettle(const Duration(seconds: 5));
    await _tap(tester, 'account-upgrade-finish');
    expect(cubit.passwords, ['password123', 'password123']);
  });

  testWidgets('an error on step 1 keeps what was typed', (tester) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    await _sendLink(tester, 'sam@example.com');
    await _emit(tester, cubit, const AuthError(AppErrorCode.network));
    expect(find.text(AppLocalizationsEn().secureSendLink), findsOneWidget);
    expect(
      tester
          .widget<EditableText>(_field('account-upgrade-email'))
          .controller
          .text,
      'sam@example.com',
    );
  });

  testWidgets('show and hide password', (tester) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    final l10n = AppLocalizationsEn();
    await _toPasswordStep(tester, cubit);
    bool obscured() => tester
        .widget<EditableText>(_field('account-upgrade-password'))
        .obscureText;
    expect(obscured(), isTrue);
    expect(find.byTooltip(l10n.secureShowPassword), findsOneWidget);
    await _tap(tester, 'account-upgrade-toggle-password');
    expect(obscured(), isFalse);
    expect(find.byTooltip(l10n.secureHidePassword), findsOneWidget);
    await _tap(tester, 'account-upgrade-toggle-password');
    expect(obscured(), isTrue);
  });

  testWidgets('email and password are left-to-right even in Arabic', (
    tester,
  ) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit, locale: _ar);
    EditableText editable(String key) =>
        tester.widget<EditableText>(_field(key));
    final email = editable('account-upgrade-email');
    expect(email.textDirection, TextDirection.ltr);
    expect(email.autocorrect, isFalse);
    expect(email.enableSuggestions, isFalse);
    expect(email.keyboardType, TextInputType.emailAddress);
    expect(editable('account-upgrade-name').textDirection, isNull);
    await _toPasswordStep(tester, cubit);
    final password = editable('account-upgrade-password');
    expect(password.textDirection, TextDirection.ltr);
    expect(password.autocorrect, isFalse);
    expect(password.enableSuggestions, isFalse);
    expect(password.autofillHints, contains(AutofillHints.newPassword));
  });

  testWidgets('a second press while loading does not send again', (
    tester,
  ) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    await _sendLink(tester, 'sam@example.com');
    expect(cubit.state, isA<AuthLoading>());
    await _tap(tester, 'account-upgrade-send');
    await _tap(tester, 'account-upgrade-send');
    // The keyboard "done" action is ignored too.
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(cubit.upgrades, hasLength(1));
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // Fields are disabled meanwhile.
    expect(
      tester.widget<EditableText>(_field('account-upgrade-email')).readOnly,
      isTrue,
    );
  });

  testWidgets('the change-email button is disabled while loading', (
    tester,
  ) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    await _toPasswordStep(tester, cubit);
    await _type(tester, 'account-upgrade-password', 'password123');
    await _tap(tester, 'account-upgrade-finish');
    await _tap(tester, 'account-upgrade-finish');
    expect(cubit.passwords, hasLength(1));
    await _tap(tester, 'account-upgrade-change-email');
    expect(find.text(AppLocalizationsEn().secureFinish), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(
            find.byKey(const Key('account-upgrade-change-email')),
          )
          .onPressed,
      isNull,
    );
  });

  testWidgets('done button pops when it can', (tester) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    await _toPasswordStep(tester, cubit);
    cubit.emit(const AuthMessage(AppErrorCode.accountUpgradeComplete));
    await tester.pumpAndSettle();
    await _tap(tester, 'account-upgrade-done');
    await tester.pumpAndSettle();
    expect(find.text('root-page'), findsOneWidget);
  });

  testWidgets('done button goes home when it cannot pop', (tester) async {
    _size(tester, 360, 740);
    await _pump(
      tester,
      cubit: _FakeAuthCubit(),
      canPop: false,
      session: _FakeSession(
        isAnonymous: false,
        currentEmail: 'sam@example.com',
      ),
    );
    await _tap(tester, 'account-upgrade-done');
    await tester.pumpAndSettle();
    expect(find.text('home-page'), findsOneWidget);
  });

  testWidgets('an already secured account opens on the done state', (
    tester,
  ) async {
    _size(tester, 360, 740);
    await _pump(
      tester,
      cubit: _FakeAuthCubit(),
      session: _FakeSession(
        isAnonymous: false,
        currentEmail: 'sam@example.com',
      ),
    );
    final l10n = AppLocalizationsEn();
    expect(find.text(l10n.secureDoneTitle), findsOneWidget);
    expect(find.text('sam@example.com'), findsOneWidget);
    expect(find.text(l10n.secureSendLink), findsNothing);
    expect(find.byKey(const Key('account-upgrade-badge-done')), findsOneWidget);
  });

  group('only the password is missing', () {
    _FakeSession verified() => _FakeSession(
      isAnonymous: false,
      currentEmail: 'sam@example.com',
      needsPassword: true,
    );

    for (final locale in [_en, _ar]) {
      final t = _l10n(locale);
      testWidgets('opens on the password step, [${locale.languageCode}]', (
        tester,
      ) async {
        _size(tester, 360, 740);
        final cubit = _FakeAuthCubit();
        await _pump(tester, cubit: cubit, locale: locale, session: verified());

        expect(find.text(t.secureChoosePasswordTitle), findsOneWidget);
        expect(find.text(t.secureChoosePasswordBody), findsOneWidget);
        expect(find.text('sam@example.com'), findsOneWidget);
        expect(find.bySemanticsLabel(t.secureStepProgress(2)), findsOneWidget);
        expect(find.text(t.secureCheckInboxTitle), findsNothing);
        expect(find.text(t.secureCheckInboxBody), findsNothing);
        expect(find.text(t.secureCheckInboxNext), findsNothing);
        expect(
          find.byKey(const Key('account-upgrade-change-email')),
          findsNothing,
        );
        expect(find.text(t.secureDoneTitle), findsNothing);

        await _type(tester, 'account-upgrade-password', 'password123');
        await _tap(tester, 'account-upgrade-finish');
        expect(cubit.passwords, ['password123']);
        cubit.emit(const AuthMessage(AppErrorCode.accountUpgradeComplete));
        await tester.pumpAndSettle();
        expect(find.text(t.secureDoneTitle), findsOneWidget);
        expect(find.text('sam@example.com'), findsOneWidget);
      });

      testWidgets('fits 320x568 at text scale 1.3, [${locale.languageCode}]', (
        tester,
      ) async {
        _size(tester, 320, 568);
        await _pump(
          tester,
          cubit: _FakeAuthCubit(),
          locale: locale,
          textScale: 1.3,
          session: _FakeSession(
            isAnonymous: false,
            currentEmail:
                'a.very.long.address.for.testing@some-long-domain.example.com',
            needsPassword: true,
          ),
        );
        await _tap(tester, 'account-upgrade-finish');
        await _tap(tester, 'account-upgrade-toggle-password');
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('a secured account without the flag opens on done', (
      tester,
    ) async {
      _size(tester, 360, 740);
      await _pump(
        tester,
        cubit: _FakeAuthCubit(),
        session: _FakeSession(
          isAnonymous: false,
          currentEmail: 'sam@example.com',
        ),
      );
      expect(find.text(AppLocalizationsEn().secureDoneTitle), findsOneWidget);
      expect(
        find.text(AppLocalizationsEn().secureChoosePasswordTitle),
        findsNothing,
      );
    });

    testWidgets('change email stays on the password step once the link was '
        'opened', (tester) async {
      _size(tester, 360, 740);
      final session = _FakeSession(currentEmail: 'sam@example.com');
      final cubit = _FakeAuthCubit();
      await _pump(tester, cubit: cubit, session: session);
      await _toPasswordStep(tester, cubit);
      final l10n = AppLocalizationsEn();
      expect(find.text(l10n.secureCheckInboxTitle), findsOneWidget);

      // The link is opened in the meantime; the screen has not rebuilt yet.
      session
        ..needsPassword = true
        ..isAnonymous = false;
      await _tap(tester, 'account-upgrade-change-email');

      expect(find.text(l10n.secureSendLink), findsNothing);
      expect(find.text(l10n.secureChoosePasswordTitle), findsOneWidget);
      expect(find.byKey(const Key('account-upgrade-password')), findsOneWidget);
    });
  });

  testWidgets('done without any email shows no pill and no body line', (
    tester,
  ) async {
    _size(tester, 360, 740);
    await _pump(
      tester,
      cubit: _FakeAuthCubit(),
      session: _FakeSession(isAnonymous: false),
    );
    final l10n = AppLocalizationsEn();
    expect(find.text(l10n.secureDoneTitle), findsOneWidget);
    expect(find.text(l10n.secureDoneBody), findsNothing);
    expect(find.byKey(const Key('account-upgrade-email-pill')), findsNothing);
  });

  testWidgets('other messages still show a snack bar', (tester) async {
    _size(tester, 360, 740);
    final cubit = _FakeAuthCubit();
    await _pump(tester, cubit: cubit);
    await _emit(
      tester,
      cubit,
      const AuthMessage(AppErrorCode.passwordResetRequested),
    );
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text(AppLocalizationsEn().secureSendLink), findsOneWidget);
  });

  group('hero', () {
    testWidgets('uses the loaded avatar id', (tester) async {
      _size(tester, 360, 740);
      await _pump(
        tester,
        cubit: _FakeAuthCubit(),
        loadAvatarId: () async => 'a30',
      );
      await tester.pump();
      expect(_avatarAssets(tester), ['assets/avatars/a30.png']);
    });

    testWidgets(
      'falls back to the default avatar when loading fails or is null',
      (tester) async {
        _size(tester, 360, 740);
        await _pump(
          tester,
          cubit: _FakeAuthCubit(),
          loadAvatarId: () async => throw StateError('offline'),
        );
        await tester.pump();
        expect(_avatarAssets(tester), hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('a late result after the screen is gone is ignored', (
      tester,
    ) async {
      _size(tester, 360, 740);
      final completer = Completer<String?>();
      await _pump(
        tester,
        cubit: _FakeAuthCubit(),
        loadAvatarId: () => completer.future,
      );
      await tester.pumpWidget(const SizedBox());
      completer.complete('a30');
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('the badge bounces once when secured, then rests', (
      tester,
    ) async {
      _size(tester, 360, 740);
      final cubit = _FakeAuthCubit();
      await _pump(tester, cubit: cubit);
      await _toPasswordStep(tester, cubit);
      await _emit(
        tester,
        cubit,
        const AuthMessage(AppErrorCode.accountUpgradeComplete),
      );
      await tester.pump(const Duration(milliseconds: 120));
      final mid = tester.getSize(
        find.byKey(const Key('account-upgrade-badge-done')),
      );
      // The size does not change (it is a transform); the transition is a
      // ScaleTransition that is running.
      expect(mid.width, 36);
      final scale = tester.widget<ScaleTransition>(
        find.ancestor(
          of: find.byKey(const Key('account-upgrade-badge-done')),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(scale.scale.value, greaterThan(1));
      await tester.pumpAndSettle();
      expect(scale.scale.value, 1);
    });

    testWidgets('with reduced motion the final state shows at once', (
      tester,
    ) async {
      _size(tester, 360, 740);
      final cubit = _FakeAuthCubit();
      await _pump(tester, cubit: cubit, disableAnimations: true);
      await _toPasswordStep(tester, cubit);
      await _emit(
        tester,
        cubit,
        const AuthMessage(AppErrorCode.accountUpgradeComplete),
      );
      final scale = tester.widget<ScaleTransition>(
        find.ancestor(
          of: find.byKey(const Key('account-upgrade-badge-done')),
          matching: find.byType(ScaleTransition),
        ),
      );
      expect(scale.scale.value, 1);
    });
  });

  group('no overflow at 320x640, text scale 1.3, keyboard open', () {
    for (final locale in [_en, _ar]) {
      for (final dark in [true, false]) {
        for (final keyboard in [0.0, 250.0]) {
          final name =
              '${locale.languageCode} ${dark ? 'dark' : 'light'} keyboard $keyboard';

          testWidgets('form with errors, $name', (tester) async {
            _size(tester, 320, 640);
            await _pump(
              tester,
              cubit: _FakeAuthCubit(),
              locale: locale,
              dark: dark,
              textScale: 1.3,
              keyboard: keyboard,
            );
            await _type(tester, 'account-upgrade-name', '');
            await _tap(tester, 'account-upgrade-send');
            expect(tester.takeException(), isNull);
            await _type(tester, 'account-upgrade-name', 'a');
            await _type(tester, 'account-upgrade-email', 'x' * 60);
            expect(tester.takeException(), isNull);
          });

          testWidgets('password step with errors, $name', (tester) async {
            _size(tester, 320, 640);
            final cubit = _FakeAuthCubit();
            await _pump(
              tester,
              cubit: cubit,
              locale: locale,
              dark: dark,
              textScale: 1.3,
              keyboard: keyboard,
            );
            await _toPasswordStep(
              tester,
              cubit,
              email:
                  'a.very.long.address.for.testing@some-long-domain.example.com',
            );
            await _tap(tester, 'account-upgrade-finish');
            await _tap(tester, 'account-upgrade-toggle-password');
            expect(tester.takeException(), isNull);
          });

          testWidgets('done, $name', (tester) async {
            _size(tester, 320, 640);
            await _pump(
              tester,
              cubit: _FakeAuthCubit(),
              locale: locale,
              dark: dark,
              textScale: 1.3,
              keyboard: keyboard,
              session: _FakeSession(
                isAnonymous: false,
                currentEmail:
                    'a.very.long.address.for.testing@some-long-domain.example.com',
              ),
            );
            expect(
              find.byKey(const Key('account-upgrade-done')),
              findsOneWidget,
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });
}

List<String> _avatarAssets(WidgetTester tester) => [
  for (final image in tester.widgetList<Image>(find.byType(Image)))
    if (image.image is AssetImage) (image.image as AssetImage).assetName,
];
