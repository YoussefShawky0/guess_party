import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/gate_redirect.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/core/router/update_required_view.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../helpers/app_version_fakes.dart';
import '../../helpers/game_ui_helpers.dart';
import '../../helpers/terms_fakes.dart';

void main() {
  setUpAll(loadGameFonts);

  late int updates;
  late int retries;
  late bool? answered;
  Completer<void>? holdRetry;

  setUp(() {
    updates = 0;
    retries = 0;
    answered = true; // still too old
    holdRetry = null;
  });

  Future<void> show(
    WidgetTester tester, {
    bool storeUpdate = true,
    bool dark = false,
    Locale locale = const Locale('en'),
    Size size = const Size(320, 640),
    double scale = 1.3,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      RepositoryProvider<GameFeedback>.value(
        value: SilentGameFeedback(),
        child: MaterialApp(
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: child!,
          ),
          home: UpdateRequiredView(
            storeUpdate: storeUpdate,
            onUpdate: () async => updates++,
            onRetry: () async {
              retries++;
              await holdRetry?.future;
              return answered;
            },
          ),
        ),
      ),
    );
    await tester.pump();
  }

  const texts = {
    'en': (
      title: 'Time to update',
      update: 'Update now',
      retry: 'Try again',
      friend: 'Ask the friend who sent you the game for the new version.',
      old: 'This version is still too old.',
    ),
    'ar': (
      title: 'اللعبة محتاجة تحديث',
      update: 'حدّث دلوقتي',
      retry: 'جرّب تاني',
      friend: 'اطلب النسخة الجديدة من صاحبك اللي بعتلك اللعبة.',
      old: 'النسخة اللي معاك لسه قديمة.',
    ),
  };

  for (final dark in [false, true]) {
    for (final code in ['en', 'ar']) {
      for (final store in [true, false]) {
        final t = texts[code]!;
        testWidgets(
          '${dark ? 'dark' : 'light'} $code, '
          '${store ? 'Google Play' : 'other'} build, 320 px at 1.3: no overflow',
          (tester) async {
            await show(
              tester,
              storeUpdate: store,
              dark: dark,
              locale: Locale(code),
            );
            expect(tester.takeException(), isNull);
            expect(find.text(t.title), findsOneWidget);
            expect(find.text(t.retry), findsOneWidget);
            expect(find.text(t.update), store ? findsOneWidget : findsNothing);
            expect(find.text(t.friend), store ? findsNothing : findsOneWidget);
            await tester.ensureVisible(find.text(t.retry));
            await tester.pump();
            expect(find.text(t.retry).hitTestable(), findsOneWidget);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }

  testWidgets('the update button runs the immediate update', (tester) async {
    await show(tester, size: const Size(412, 915), scale: 1);
    await tester.tap(find.text('Update now'));
    await tester.pump();
    expect(updates, 1);
  });

  testWidgets('retry shows a busy state, then says it is still old', (
    tester,
  ) async {
    holdRetry = Completer<void>();
    await show(tester, size: const Size(412, 915), scale: 1);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    // A second tap while busy asks nobody.
    await tester.tap(find.byType(GameButton).last);
    expect(retries, 1);

    holdRetry!.complete();
    await tester.pump();
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text(texts['en']!.old), findsOneWidget);
  });

  testWidgets('a retry that opens the gate says nothing and moves on', (
    tester,
  ) async {
    final version = FakeAppVersionService(required: true)..opensOnCheck = true;
    final gate = GateRedirect(version, FakeTermsService(TermsStatus.accepted));
    final router = GoRouter(
      initialLocation: '/update-required?from=%2Fjoin-room%3Fcode%3D1',
      refreshListenable: version,
      redirect: (context, state) => gate(state),
      routes: [
        GoRoute(
          path: AppRoutes.updateRequired,
          builder: (context, state) => UpdateRequiredView(
            storeUpdate: false,
            onUpdate: () async {},
            onRetry: () async =>
                await version.check() ? version.updateRequired : null,
          ),
        ),
        GoRoute(
          path: AppRoutes.joinRoom,
          builder: (context, state) => Text(state.uri.toString()),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.lightTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Try again'));
    await tester.pump();
    expect(find.text(texts['en']!.old), findsNothing);
    await tester.pumpAndSettle();
    expect(find.text('/join-room?code=1'), findsOneWidget);
    expect(find.text(texts['en']!.old), findsNothing);
  });

  testWidgets('a retry with no answer says it could not check', (tester) async {
    answered = null;
    await show(tester, size: const Size(412, 915), scale: 1);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pump();
    expect(
      find.text('Couldn\'t check right now. Try again in a moment.'),
      findsOneWidget,
    );
  });

  testWidgets('the page can go away while a retry is on its way', (
    tester,
  ) async {
    holdRetry = Completer<void>();
    await show(tester, size: const Size(412, 915), scale: 1);
    await tester.tap(find.text('Try again'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox.shrink());
    holdRetry!.complete();
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('system back leaves the app and reaches no other page', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await show(tester, size: const Size(412, 915), scale: 1);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(calls, contains('SystemNavigator.pop'));
    expect(find.byType(UpdateRequiredView), findsOneWidget);
  });
}
