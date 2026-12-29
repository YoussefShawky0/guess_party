import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_catalog.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_table_art.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_table_card.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_table_scene.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';

final _card = find.byKey(const Key('category-card'));
final _previous = find.byKey(const Key('category-previous'));
final _next = find.byKey(const Key('category-next'));
final _all = find.byKey(const Key('all-categories-button'));
final _retry = find.byKey(const Key('categories-retry'));

class _Scene {
  final selected = ValueNotifier<String?>(null);
  final picks = <String?>[];
  int all = 0;
  int retries = 0;

  Future<void> pump(
    WidgetTester tester, {
    String language = 'en',
    double width = 360,
    double textScale = 1,
    bool reduced = false,
    bool enabled = true,
    bool dark = true,
    CategoriesStatus status = CategoriesStatus.ready,
    String? failureMessage,
  }) async {
    await tester.binding.setSurfaceSize(Size(width, 720));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                disableAnimations: reduced,
                textScaler: TextScaler.linear(textScale),
              ),
              child: ValueListenableBuilder(
                valueListenable: selected,
                builder: (context, key, _) => CategoryTableScene(
                  status: status,
                  choices: [
                    CategoryChoice(
                      key: null,
                      picture: categoryPicture('surprise'),
                      label: context.l10n.createSurpriseUs,
                    ),
                    CategoryChoice(
                      key: 'football',
                      picture: categoryPicture('football_players'),
                      label: language == 'ar'
                          ? 'لاعيبة الكورة'
                          : 'Football players',
                    ),
                    CategoryChoice(
                      key: 'animals',
                      picture: categoryPicture('animals'),
                      label: language == 'ar' ? 'حيوانات' : 'Animals',
                    ),
                  ],
                  selected: key,
                  onSelected: (key) {
                    picks.add(key);
                    selected.value = key;
                  },
                  onShowAll: () => all++,
                  onRetry: () => retries++,
                  enabled: enabled,
                  topInset: 24,
                  failureMessage: failureMessage,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

CategoryTableCard _visual(WidgetTester tester) =>
    tester.widget<CategoryTableCard>(find.byType(CategoryTableCard));

void main() {
  for (final (platform, top) in [
    (TargetPlatform.iOS, -16.0),
    (TargetPlatform.android, -62.0),
  ]) {
    testWidgets('the cord starts in the right place on ${platform.name}', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = platform;
      await tester.pumpWidget(
        const Directionality(
          textDirection: TextDirection.ltr,
          child: CategoryTableArt(
            scale: 1,
            inset: 62,
            width: 360,
            table: false,
          ),
        ),
      );
      expect(
        find.descendant(
          of: find.byType(CategoryTableArt),
          matching: find.byType(CustomPaint),
        ),
        paints..line(p1: Offset(180, top), p2: const Offset(180, 34)),
      );
      debugDefaultTargetPlatformOverride = null;
    });
  }

  for (final language in ['en', 'ar']) {
    testWidgets('$language arrows and swipes wrap in reading direction', (
      tester,
    ) async {
      final scene = _Scene();
      await scene.pump(tester, language: language, reduced: true);
      final rtl = language == 'ar';
      expect(tester.getCenter(_previous).dx > tester.getCenter(_next).dx, rtl);
      await tester.tap(_previous);
      await tester.pump();
      expect(scene.selected.value, 'animals');
      await tester.tap(_next);
      await tester.pump();
      expect(scene.selected.value, isNull);
      await tester.drag(_card, Offset(rtl ? 85 : -85, 0));
      await tester.pump();
      expect(scene.selected.value, 'football');
      await tester.drag(_card, Offset(rtl ? -85 : 85, 0));
      await tester.pump();
      expect(scene.selected.value, isNull);
      await tester.tap(_all);
      expect(scene.all, 1);
      expect(
        find.text(tester.element(_all).l10n.createAllCategories(2)),
        findsOneWidget,
      );
    });

    testWidgets('$language semantics provide one adjustable card', (
      tester,
    ) async {
      final scene = _Scene();
      await scene.pump(tester, language: language, reduced: true);
      final l10n = tester.element(_card).l10n;
      final card = find.bySemanticsLabel(l10n.createCategoryQuestion);
      var node = tester.getSemantics(card);
      expect(node.value, l10n.createSurpriseUs);
      expect(node.getSemanticsData().flagsCollection.isLiveRegion, isFalse);
      node.owner!.performAction(node.id, SemanticsAction.increase);
      await tester.pump();
      node = tester.getSemantics(card);
      expect(node.value, _visual(tester).choice!.label);
      node.owner!.performAction(node.id, SemanticsAction.decrease);
      await tester.pump();
      node = tester.getSemantics(card);
      node.owner!.performAction(node.id, SemanticsAction.tap);
      expect(scene.picks, ['football', null]);
      expect(scene.all, 1);
      expect(
        find.bySemanticsLabel(l10n.createPreviousCategory),
        findsOneWidget,
      );
      expect(find.byTooltip(l10n.createNextCategory), findsOneWidget);
    });
  }

  testWidgets('rapid taps and outside changes animate the latest selection', (
    tester,
  ) async {
    final scene = _Scene();
    await scene.pump(tester);
    await tester.tap(_next);
    await tester.tap(_next);
    await tester.tap(_next);
    await tester.tap(_next);
    await tester.pump();
    expect(scene.picks, ['football', 'animals', null, 'football']);
    expect(_visual(tester).choice!.key, 'football');
    expect(_visual(tester).slide, greaterThan(0));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(_previous);
    await tester.pump();
    expect(_visual(tester).slide, lessThan(0));
    await tester.pump(const Duration(milliseconds: 220));
    expect(_visual(tester).slide, 0);
    scene.selected.value = 'animals';
    await tester.pump();
    expect(_visual(tester).choice!.key, 'animals');
    expect(_visual(tester).slide, lessThan(0));
    await scene.pump(tester, reduced: true);
    expect(_visual(tester).slide, 0);
    await tester.tap(_next);
    await tester.pump();
    expect(_visual(tester).slide, 0);
    await tester.pumpAndSettle();
    expect(_visual(tester).slide, 0);
  });

  testWidgets('disabled controls and retry ignore input', (tester) async {
    final scene = _Scene();
    await scene.pump(tester, enabled: false, reduced: true);
    for (final control in [_previous, _next, _all, _card]) {
      await tester.tap(control);
    }
    await tester.drag(_card, const Offset(-85, 0));
    expect(scene.picks, isEmpty);
    expect(scene.all, 0);
    await scene.pump(tester, status: CategoriesStatus.failed, enabled: false);
    await tester.tap(_retry);
    expect(scene.retries, 0);
    await scene.pump(tester, status: CategoriesStatus.empty);
    await tester.tap(_retry);
    expect(scene.retries, 1);
  });

  for (final width in [320.0, 360.0, 411.0, 800.0]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('all statuses fit at $width px and $scale text scale', (
        tester,
      ) async {
        final scene = _Scene();
        for (final language in ['ar', 'en']) {
          double? height;
          for (final status in CategoriesStatus.values) {
            await scene.pump(
              tester,
              width: width,
              textScale: scale,
              language: language,
              status: status,
              dark: language == 'ar',
              reduced: true,
              failureMessage: List.filled(
                20,
                'Connection interrupted.',
              ).join(' '),
            );
            final size = tester.getSize(find.byType(CategoryTableScene));
            height ??= size.height;
            expect(size.height, height);
            expect(size.width, width);
            expect(_card, findsOneWidget);
            expect(
              _next,
              status == CategoriesStatus.ready ||
                      status == CategoriesStatus.loading
                  ? findsOneWidget
                  : findsNothing,
            );
            if (status == CategoriesStatus.loading) {
              expect(
                tester
                    .widget<IconButton>(
                      find.descendant(
                        of: _next,
                        matching: find.byType(IconButton),
                      ),
                    )
                    .onPressed,
                isNull,
                reason: 'the arrows wait for the categories',
              );
              expect(
                find.byKey(const Key('all-categories-button')),
                findsNothing,
              );
            }
            expect(
              find.byKey(const Key('categories-loading')),
              status == CategoriesStatus.loading
                  ? findsOneWidget
                  : findsNothing,
            );
            if (status == CategoriesStatus.ready) {
              expect(
                tester.getSize(_previous).shortestSide,
                greaterThanOrEqualTo(48),
              );
            }
            if (status == CategoriesStatus.failed ||
                status == CategoriesStatus.empty) {
              expect(
                find.byKey(const Key('categories-problem')),
                findsOneWidget,
              );
              expect(_retry, findsOneWidget);
            }
            expect(tester.takeException(), isNull);
          }
        }
      });
    }
  }
}
