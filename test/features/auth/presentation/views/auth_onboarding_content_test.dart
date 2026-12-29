import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/auth_onboarding_content.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/auth_stage.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'auth_test_harness.dart';

void main() {
  testWidgets('shows the approved English sign-in screen and its actions', (
    tester,
  ) async {
    var starts = 0;
    var logins = 0;
    await _pump(tester, onStart: () => starts++, onLogin: () => logins++);

    expect(find.byKey(const Key('auth-figures')), findsOneWidget);
    expect(find.text("Who's the imposter?"), findsOneWidget);
    expect(find.text("The crew's game. 4 to 10 players"), findsOneWidget);
    expect(find.text("What's your name?"), findsOneWidget);
    expect(find.text('Your friends will see this name'), findsOneWidget);
    expect(find.text("Let's play"), findsOneWidget);
    expect(find.text('I have an account'), findsOneWidget);

    await tester.tap(find.byKey(const Key('guest-start-button')));
    await tester.tap(find.byKey(const Key('auth-login-action')));
    expect(starts, 1);
    expect(logins, 1);
  });

  testWidgets('shows the Arabic screen in RTL', (tester) async {
    await _pump(tester, locale: const Locale('ar'));

    expect(find.text('مين الإمبوستر؟'), findsOneWidget);
    expect(find.text('لعبة الشلة. 4 لـ 10 لاعيبة'), findsOneWidget);
    expect(find.text('اسمك إيه؟'), findsOneWidget);
    expect(find.text('أصحابك هيشوفوك بالاسم ده'), findsOneWidget);
    expect(find.text('يلا نلعب'), findsOneWidget);
    expect(find.text('عندي حساب'), findsOneWidget);
    expect(
      tester
          .widget<Directionality>(find.byType(Directionality).first)
          .textDirection,
      TextDirection.rtl,
    );
  });

  testWidgets('the blue stage reaches both sides of a wide screen', (
    tester,
  ) async {
    await _pump(tester);
    tester.view.physicalSize = const Size(1000, 956);
    await tester.pump();

    expect(tester.getSize(find.byType(AuthStage)).width, 1000);
  });

  testWidgets('the session-ended message stays on this screen', (tester) async {
    await _pump(tester, sessionEnded: true);

    expect(find.byKey(const Key('session-ended-message')), findsOneWidget);
  });

  testWidgets('accepts an Arabic name', (tester) async {
    await _pump(tester, locale: const Locale('ar'));

    await tester.enterText(
      find.byKey(const Key('guest-username-field')),
      'محمد',
    );

    expect(tester.state<FormState>(find.byType(Form)).validate(), isTrue);
  });

  testWidgets(
    'the main button is disabled and the field locked while loading',
    (tester) async {
      var starts = 0;
      await _pump(tester, isLoading: true, onStart: () => starts++);

      final field = tester.widget<TextFormField>(
        find.byKey(const Key('guest-username-field')),
      );
      expect(field.enabled, isFalse);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      await tester.tap(find.byKey(const Key('guest-start-button')));
      expect(starts, 0);
    },
  );

  testWidgets('the keyboard leaves the field and the button on screen', (
    tester,
  ) async {
    await _pump(tester, keyboard: 300);
    await tester.showKeyboard(find.byKey(const Key('guest-username-field')));
    await tester.pumpAndSettle();

    const visibleBottom = 790.0 - 300;
    expect(
      tester.getBottomLeft(find.byKey(const Key('guest-username-field'))).dy,
      lessThanOrEqualTo(visibleBottom),
    );
    expect(
      tester.getBottomLeft(find.byType(GameButton)).dy,
      lessThanOrEqualTo(visibleBottom),
    );
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final dark in const [true, false]) {
      testWidgets('fits 320x640 at text scale 1.3 in $locale, dark: $dark', (
        tester,
      ) async {
        await _pump(
          tester,
          locale: locale,
          dark: dark,
          size: const Size(320, 640),
          textScale: 1.3,
          sessionEnded: true,
        );

        expect(tester.takeException(), isNull);
      });
    }
  }

  testWidgets('has no overflow at 200 percent text scale on phone and tablet', (
    tester,
  ) async {
    for (final size in const [Size(360, 800), Size(800, 1000)]) {
      await _pump(tester, size: size, textScale: 2, sessionEnded: true);
      expect(tester.takeException(), isNull, reason: 'overflow at $size');
    }
  });

  testWidgets('the name field is as tall as drawn', (tester) async {
    await _pump(tester);
    final box = tester.getSize(find.byKey(const Key('guest-username-field')));
    expect(box.height, closeTo(63, 3));
  });

  testWidgets('is centred in 600 px on a tablet without overflow', (
    tester,
  ) async {
    await _pump(tester, size: const Size(900, 1200));

    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(GameButton)).width,
      lessThanOrEqualTo(600),
    );
  });
}

Future<void> _pump(
  WidgetTester tester, {
  Locale locale = const Locale('en'),
  bool dark = true,
  Size size = const Size(360, 790),
  double textScale = 1,
  double keyboard = 0,
  bool isLoading = false,
  bool sessionEnded = false,
  VoidCallback? onStart,
  VoidCallback? onLogin,
}) {
  final controller = TextEditingController();
  addTearDown(controller.dispose);
  return pumpAuthPage(
    tester,
    cubit: FakeAuthCubit(),
    locale: locale,
    dark: dark,
    size: size,
    textScale: textScale,
    keyboard: keyboard,
    settle: !isLoading,
    page: Scaffold(
      body: AuthOnboardingContent(
        formKey: GlobalKey<FormState>(),
        usernameController: controller,
        isLoading: isLoading,
        sessionEnded: sessionEnded,
        onStartPlaying: onStart ?? () {},
        onLogin: onLogin ?? () {},
      ),
    ),
  );
}
