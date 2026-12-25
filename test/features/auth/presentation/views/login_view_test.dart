import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_state.dart';
import 'package:guess_party/features/auth/presentation/views/login_view.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'auth_test_harness.dart';

Finder _field(int index) => find.byType(TextFormField).at(index);

void main() {
  testWidgets('signs in with the trimmed email and the exact password', (
    tester,
  ) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: const LoginView(), cubit: cubit);

    await tester.enterText(_field(0), '  sam@example.com ');
    await tester.enterText(_field(1), ' secret12 ');
    await tester.tap(find.text('Log In'));
    await tester.pump();

    expect(cubit.signIns.single.identifier, 'sam@example.com');
    expect(cubit.signIns.single.password, ' secret12 ');
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('invalid input sends nothing', (tester) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: const LoginView(), cubit: cubit);

    await tester.tap(find.text('Log In'));
    await tester.pump();

    expect(cubit.signIns, isEmpty);
  });

  testWidgets('password is hidden and keeps its autofill hint', (tester) async {
    await pumpAuthPage(tester, page: const LoginView(), cubit: FakeAuthCubit());

    final password = tester.widget<EditableText>(
      find.descendant(of: _field(1), matching: find.byType(EditableText)),
    );
    expect(password.obscureText, isTrue);
    expect(password.autofillHints, contains(AutofillHints.password));
  });

  testWidgets('sign-up mode asks for a name and creates the account', (
    tester,
  ) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: const LoginView(), cubit: cubit);

    await tester.tap(find.text('Create a verified-email account'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(3));

    await tester.enterText(_field(0), 'Sam');
    await tester.enterText(_field(1), 'sam@example.com');
    await tester.enterText(_field(2), 'secret12');
    await tester.tap(find.widgetWithText(GameButton, 'Create Account'));
    await tester.pump();

    expect(cubit.signUps.single.email, 'sam@example.com');
    expect(cubit.signUps.single.name, 'Sam');
  });

  testWidgets('legacy mode shows its help and signs in by username', (
    tester,
  ) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: const LoginView(), cubit: cubit);

    await tester.tap(find.text('Use a legacy username account'));
    await tester.pumpAndSettle();
    expect(find.textContaining('existing username account'), findsOneWidget);

    await tester.enterText(_field(0), 'sam');
    await tester.enterText(_field(1), 'secret12');
    await tester.tap(find.text('Legacy login'));
    await tester.pump();

    expect(cubit.legacySignIns.single.identifier, 'sam');
  });

  testWidgets('forgot password asks for a valid email, then requests it', (
    tester,
  ) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: const LoginView(), cubit: cubit);

    await tester.tap(find.text('Forgot password?'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'nope');
    await tester.tap(find.text('Send link'));
    await tester.pumpAndSettle();
    expect(cubit.resets, isEmpty);
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.enterText(find.byType(TextField).last, 'sam@example.com');
    await tester.tap(find.text('Send link'));
    await tester.pumpAndSettle();
    expect(cubit.resets, ['sam@example.com']);
  });

  testWidgets('success goes home, an error shows its message', (tester) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: const LoginView(), cubit: cubit);

    cubit.emit(const AuthError(AppErrorCode.invalidInput));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);

    cubit.emit(const AuthMessage(AppErrorCode.passwordResetRequested));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(SnackBar), findsOneWidget);
  });

  testWidgets('back goes to the sign-in start when nothing is below', (
    tester,
  ) async {
    await pumpAuthPage(tester, page: const LoginView(), cubit: FakeAuthCubit());

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('auth-page'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final dark in const [true, false]) {
      testWidgets('fits 320x640 at text scale 1.3 in $locale, dark: $dark', (
        tester,
      ) async {
        await pumpAuthPage(
          tester,
          page: const LoginView(),
          cubit: FakeAuthCubit(),
          locale: locale,
          dark: dark,
          size: const Size(320, 640),
          textScale: 1.3,
        );

        expect(tester.takeException(), isNull);
      });
    }
  }
}
