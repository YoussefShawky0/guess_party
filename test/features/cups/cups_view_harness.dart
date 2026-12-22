import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// A routed app with the real theme and l10n, like the real one.
Widget routedApp(
  GoRouter router, {
  Locale locale = const Locale('en'),
  double textScale = 1,
}) {
  return RepositoryProvider<GameFeedback>.value(
    value: SilentGameFeedback(),
    child: MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.darkTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
    ),
  );
}

/// A page that only says where it is.
Widget marker(String text) => Scaffold(body: Center(child: Text(text)));

void useSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The background animates forever: never pumpAndSettle.
Future<void> settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// Both texts are inside [row] and share a line: their vertical ranges
/// overlap, so one is never drawn under the other.
void expectSameRow(WidgetTester tester, Finder a, Finder b, Finder row) {
  final rowRect = tester.getRect(row);
  final first = tester.getRect(a);
  final second = tester.getRect(b);
  expect(rowRect.top <= first.top && first.bottom <= rowRect.bottom, isTrue);
  expect(rowRect.top <= second.top && second.bottom <= rowRect.bottom, isTrue);
  expect(
    first.top < second.bottom && second.top < first.bottom,
    isTrue,
    reason: 'name $first and points $second are on different lines',
  );
}
