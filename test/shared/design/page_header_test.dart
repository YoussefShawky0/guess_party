import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/l10n/app_localizations.dart';

Widget _app(Widget header, {Locale locale = const Locale('en')}) => MaterialApp(
  theme: AppTheme.darkTheme,
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: header),
);

void main() {
  testWidgets('shows the title and a 44 px back button that calls onBack', (
    tester,
  ) async {
    var backs = 0;
    await tester.pumpWidget(
      _app(PageHeader(title: 'Store', onBack: () => backs++)),
    );

    expect(find.text('Store'), findsOneWidget);
    final back = find.byKey(const Key('page-header-back'));
    expect(tester.getSize(find.byType(Tooltip)), const Size(44, 44));
    await tester.tap(back);
    expect(backs, 1);
  });

  testWidgets('by default it pops the route', (tester) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const Scaffold(body: PageHeader(title: 'Next')),
              ),
            ),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsOneWidget);

    await tester.tap(find.byKey(const Key('page-header-back')));
    await tester.pumpAndSettle();
    expect(find.text('Next'), findsNothing);
  });

  testWidgets('the back button is first in the reading direction', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const PageHeader(title: 'x'), locale: const Locale('ar')),
    );
    final box = tester.getCenter(find.byKey(const Key('page-header-back')));
    expect(box.dx, greaterThan(200));
    expect(tester.takeException(), isNull);
  });
}
