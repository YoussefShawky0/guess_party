import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';

Future<void> _open(
  WidgetTester tester, {
  required void Function(String?) onResult,
  String? selectedId,
  String locale = 'en',
  double textScale = 1,
}) async {
  tester.view.physicalSize = const Size(400, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(locale),
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async => onResult(
                await showAvatarPicker(context, selectedId: selectedId),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the title and returns the tapped avatar id', (
    tester,
  ) async {
    String? result;
    var called = false;
    await _open(
      tester,
      onResult: (id) {
        result = id;
        called = true;
      },
    );

    expect(find.text('Choose your avatar'), findsOneWidget);
    await tester.tap(find.byKey(const Key('avatar-option-a02')));
    await tester.pumpAndSettle();

    expect(called, isTrue);
    expect(result, 'a02');
    expect(find.text('Choose your avatar'), findsNothing);
  });

  testWidgets('marks only the selected avatar and tiles are big enough', (
    tester,
  ) async {
    await _open(tester, onResult: (_) {}, selectedId: 'a01');

    expect(find.byKey(const Key('avatar-selected-badge')), findsOneWidget);
    final selected = find.byKey(const Key('avatar-option-a01'));
    expect(
      find.descendant(
        of: selected,
        matching: find.byKey(const Key('avatar-selected-badge')),
      ),
      findsOneWidget,
    );
    final size = tester.getSize(selected);
    expect(size.width, greaterThanOrEqualTo(64));
    expect(size.height, greaterThanOrEqualTo(64));

    final semantics = tester.getSemantics(selected);
    expect(semantics.label, 'Avatar 1');
    expect(semantics.flagsCollection.isSelected.name, isNot('none'));
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('does not overflow at text scale 2.0 ($locale)', (
      tester,
    ) async {
      await _open(
        tester,
        onResult: (_) {},
        locale: locale,
        textScale: 2,
        selectedId: 'a24',
      );

      expect(tester.takeException(), isNull);
      // The last avatar is reachable by scrolling.
      await tester.scrollUntilVisible(
        find.byKey(Key('avatar-option-${AvatarCatalog.freeIds.last}')),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(tester.takeException(), isNull);
    });
  }
}
