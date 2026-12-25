import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_catalog.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_strip.dart';
import 'package:guess_party/l10n/app_localizations.dart';

const _names = [
  'surprise',
  'football_players',
  'animals',
  'foods',
  'places',
  'clothes',
  'islamic_figures',
  'daily_products',
  'professions',
  'sports',
  'transport',
  'fruits_vegetables',
  'countries',
];
final _choices = [
  for (final (index, name) in _names.indexed)
    CategoryChoice(
      key: index == 0 ? null : name,
      label: 'Category $index',
      picture: categoryPicture(name),
    ),
];
Finder _tile(String key) => find.byKey(Key('category-tile-$key'));
ScrollPosition _position(WidgetTester tester) =>
    tester.state<ScrollableState>(find.byType(Scrollable)).position;

class _Strip {
  final selected = ValueNotifier<String?>(null);
  final picked = <String?>[];

  Future<void> pump(
    WidgetTester tester, {
    String language = 'en',
    double width = 360,
    double textScale = 1,
    bool reduced = false,
    bool enabled = true,
    CategoriesStatus status = CategoriesStatus.ready,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, 250));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        theme: language == 'ar' ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: reduced,
                textScaler: TextScaler.linear(textScale),
              ),
              child: ValueListenableBuilder(
                valueListenable: selected,
                builder: (context, key, _) => CategoryStrip(
                  status: status,
                  choices: _choices,
                  selected: key,
                  enabled: enabled,
                  onSelected: (key) {
                    picked.add(key);
                    selected.value = key;
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void main() {
  for (final language in ['ar', 'en']) {
    testWidgets(
      '$language lays out tiles in reading order with selected semantics',
      (tester) async {
        final strip = _Strip();
        await strip.pump(tester, language: language);
        final first = _tile('surprise');
        final second = _tile('football_players');
        expect(tester.getSize(first), const Size(56, 56));
        final delta = tester.getCenter(second).dx - tester.getCenter(first).dx;
        expect(delta, language == 'ar' ? -65 : 65);
        expect(tester.getTopLeft(first).dx, language == 'ar' ? 286 : 18);
        final semantics = tester.getSemantics(first).getSemanticsData();
        expect(semantics.label, 'Category 0');
        expect(semantics.flagsCollection.isButton, isTrue);
        expect(semantics.flagsCollection.isSelected, Tristate.isTrue);
        expect(semantics.hasAction(SemanticsAction.tap), isTrue);
        await tester.tap(second);
        await tester.pumpAndSettle();
        expect(strip.picked, ['football_players']);
        expect(
          tester
              .getSemantics(second)
              .getSemanticsData()
              .flagsCollection
              .isSelected,
          Tristate.isTrue,
        );
      },
    );
  }

  testWidgets(
    'initial and reduced-motion reveals jump; normal changes scroll',
    (tester) async {
      final strip = _Strip()..selected.value = 'countries';
      await strip.pump(tester);
      await tester.pump();
      await tester.pump();
      expect(_position(tester).pixels, greaterThan(0));
      expect(_tile('countries').hitTestable(), findsOneWidget);
      expect(_position(tester).isScrollingNotifier.value, isFalse);
      final edge = _position(tester).pixels;
      strip.selected.value = null;
      await tester.pump();
      expect(_position(tester).isScrollingNotifier.value, isTrue);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(_position(tester).pixels, inExclusiveRange(18, edge));
      await tester.pumpAndSettle();
      expect(_tile('surprise').hitTestable(), findsOneWidget);
      await strip.pump(tester, reduced: true);
      strip.selected.value = 'countries';
      await tester.pump();
      expect(_position(tester).isScrollingNotifier.value, isFalse);
      await tester.pump();
      expect(_tile('countries').hitTestable(), findsOneWidget);
    },
  );

  testWidgets('disabled strip ignores tile taps and horizontal drags', (
    tester,
  ) async {
    final strip = _Strip();
    await strip.pump(tester, enabled: false);
    await tester.tap(_tile('football_players'));
    await tester.drag(find.byType(ListView), const Offset(-240, 0));
    await tester.pumpAndSettle();
    expect(strip.picked, isEmpty);
    expect(_position(tester).pixels, 0);
  });

  for (final width in [320.0, 360.0, 411.0, 800.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('strip statuses fit at $width px and $scale text scale', (
        tester,
      ) async {
        final strip = _Strip();
        for (final language in ['ar', 'en']) {
          for (final status in CategoriesStatus.values) {
            await strip.pump(
              tester,
              width: width,
              textScale: scale,
              reduced: true,
              status: status,
              language: language,
            );
            expect(tester.getSize(find.byType(CategoryStrip)), Size(width, 56));
            if (status != CategoriesStatus.ready) {
              expect(find.byType(Scrollable), findsNothing);
              expect(find.bySemanticsLabel('Category 0'), findsNothing);
            }
            expect(tester.takeException(), isNull);
          }
        }
      });
    }
  }
}
