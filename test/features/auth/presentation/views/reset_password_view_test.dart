import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_state.dart';
import 'package:guess_party/features/auth/presentation/views/reset_password_view.dart';

import 'auth_test_harness.dart';

ResetPasswordView _page({bool recovery = true}) => ResetPasswordView(
  session: FakeRecoverySession(hasPasswordRecoverySession: recovery),
);

void main() {
  testWidgets('a password that does not match is refused', (tester) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: _page(), cubit: cubit);

    await tester.enterText(find.byType(TextFormField).at(0), 'secret12');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret13');
    await tester.tap(find.text('Update password'));
    await tester.pump();

    expect(cubit.recovered, isEmpty);
    expect(find.text('Passwords do not match'), findsOneWidget);
  });

  testWidgets('matching passwords are sent once and the button waits', (
    tester,
  ) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: _page(), cubit: cubit);

    await tester.enterText(find.byType(TextFormField).at(0), 'secret12');
    await tester.enterText(find.byType(TextFormField).at(1), 'secret12');
    await tester.tap(find.text('Update password'));
    await tester.pump();

    expect(cubit.recovered, ['secret12']);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });

  testWidgets('both fields are hidden and ask for a new password', (
    tester,
  ) async {
    await pumpAuthPage(tester, page: _page(), cubit: FakeAuthCubit());

    for (var i = 0; i < 2; i++) {
      final editable = tester.widget<EditableText>(
        find.descendant(
          of: find.byType(TextFormField).at(i),
          matching: find.byType(EditableText),
        ),
      );
      expect(editable.obscureText, isTrue);
      expect(editable.autofillHints, contains(AutofillHints.newPassword));
    }
  });

  testWidgets('an updated password goes to sign-in', (tester) async {
    final cubit = FakeAuthCubit();
    await pumpAuthPage(tester, page: _page(), cubit: cubit);

    cubit.emit(const AuthPasswordUpdated());
    await tester.pumpAndSettle();

    expect(find.text('login-page'), findsOneWidget);
  });

  testWidgets('an expired link offers the way back to sign-in', (tester) async {
    await pumpAuthPage(
      tester,
      page: _page(recovery: false),
      cubit: FakeAuthCubit(),
    );

    expect(find.byType(TextFormField), findsNothing);
    await tester.tap(find.text('Return to login'));
    await tester.pumpAndSettle();

    expect(find.text('login-page'), findsOneWidget);
  });

  for (final recovery in const [true, false]) {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      for (final dark in const [true, false]) {
        testWidgets('fits 320x640 at text scale 1.3 in $locale, dark: $dark, '
            'recovery: $recovery', (tester) async {
          await pumpAuthPage(
            tester,
            page: _page(recovery: recovery),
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
}
