import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

void main() {
  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const Scaffold(body: Text('home')),
      routes: {
        '/error': (_) => Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => ErrorSnackBar.show(context, 'Broken'),
              child: const Text('fail'),
            ),
          ),
        ),
      },
    ),
  );

  Future<void> showThenLeave(WidgetTester tester) async {
    await pump(tester);
    final navigator = tester.state<NavigatorState>(find.byType(Navigator));
    navigator.pushNamed('/error');
    await tester.pumpAndSettle();
    await tester.tap(find.text('fail'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    navigator.pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('home'), findsOneWidget);
    expect(find.text('Broken'), findsOneWidget);
  }

  testWidgets('an error goes away on its own', (tester) async {
    await showThenLeave(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    expect(find.text('Broken'), findsNothing);
  });

  testWidgets('OK works after the screen that failed is gone', (tester) async {
    await showThenLeave(tester);
    await tester.tap(find.byType(SnackBarAction));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
    expect(find.text('Broken'), findsNothing);
  });
}
