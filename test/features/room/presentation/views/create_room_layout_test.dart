import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_tile_grid.dart';
import 'package:guess_party/features/room/presentation/views/widgets/mode_switch.dart';
import 'package:guess_party/shared/design/shimmer.dart';

import 'create_room_test_support.dart';

class _Setup {
  const _Setup(this.name, this.size, this.textScale, this.keyboard);

  final String name;
  final Size size;
  final double textScale;
  final double keyboard;
}

const _setups = [
  _Setup('320x568 text 1.3', Size(320, 568), 1.3, 0),
  _Setup('360x640 keyboard 280', Size(360, 640), 1, 280),
];

/// Scrolls [finder] into view, taps it and lets everything settle.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Rect _bar(WidgetTester tester) =>
    tester.getRect(find.byKey(const Key('setup-bottom-bar')));

void main() {
  for (final width in [320.0, 390.0]) {
    for (final locale in ['ar', 'en']) {
      testWidgets('category placeholders match the grid at $width in $locale', (
        tester,
      ) async {
        final categories = Completer<Map<String, String>>();
        await pumpCreateRoom(
          tester,
          locale: Locale(locale),
          size: Size(width, 640),
          textScale: 1.3,
          query: FakeQuery(() => categories.future),
          settle: false,
        );

        final loading = find.byKey(const Key('categories-loading'));
        final placeholders = find.descendant(
          of: loading,
          matching: find.byType(ShimmerBlock),
        );
        expect(placeholders, findsNWidgets(6));
        final gridRect = tester.getRect(loading);
        final tileRects = [
          for (var i = 0; i < 6; i++) tester.getRect(placeholders.at(i)),
        ];
        expect(tester.takeException(), isNull);

        categories.complete(serverCategories);
        await tester.pump();
        final ready = find.byType(CategoryTileGrid);
        final tiles = find.descendant(
          of: ready,
          matching: find.byType(CategoryTile),
        );
        expect(tester.getRect(ready), gridRect);
        expect(tiles, findsNWidgets(6));
        for (var i = 0; i < 6; i++) {
          expect(tester.getRect(tiles.at(i)), tileRects[i]);
        }
        expect(tester.takeException(), isNull);
      });
    }
  }

  for (final setup in _setups) {
    for (final locale in ['ar', 'en']) {
      for (final dark in [true, false]) {
        final label = '${setup.name}, $locale, ${dark ? 'dark' : 'light'}';

        testWidgets('both steps fit without overflow: $label', (tester) async {
          await pumpCreateRoom(
            tester,
            locale: Locale(locale),
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            size: setup.size,
            textScale: setup.textScale,
            keyboard: setup.keyboard,
          );
          expect(tester.takeException(), isNull, reason: 'online step 1');

          await _tap(tester, find.byKey(const Key('more-settings-toggle')));
          expect(tester.takeException(), isNull, reason: 'more settings');

          await _tap(tester, find.byKey(const Key('all-categories-button')));
          expect(tester.takeException(), isNull, reason: 'all categories');
          await tester.tap(
            find.descendant(
              of: find.byKey(const Key('all-categories-grid')),
              matching: tile('islamic_figures'),
            ),
          );
          await tester.pumpAndSettle();

          await _tap(tester, find.byKey(const Key('mode-local')));
          expect(tester.takeException(), isNull, reason: 'shared step 1');

          await _tap(tester, primaryButton());
          expect(find.byKey(const Key('roster-field-0')), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'step 2');

          await _tap(tester, find.byKey(const Key('roster-field-3')));
          await tester.enterText(
            find.byKey(const Key('roster-field-3')),
            'Alexander The Great',
          );
          // Done on the last row: every problem shows.
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('roster-error-3')), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'step 2 with errors');

          // The pinned bar stays on screen, above the keyboard.
          final bar = _bar(tester);
          expect(
            bar.bottom,
            lessThanOrEqualTo(setup.size.height - setup.keyboard + 0.5),
          );
          expect(bar.top, greaterThan(0));
        });
      }
    }
  }
  for (final locale in ['ar', 'en']) {
    testWidgets('the saved group card fits at 320x568 text 1.3 ($locale)', (
      tester,
    ) async {
      final store = FakeSetupStore(
        const SavedRoomSetup(
          lastMode: 'local',
          group: LocalGroup(
            names: ['Alexander', 'Bartholomew', 'Christopher', 'Maximilian'],
            avatarIds: [null, null, null, null],
          ),
        ),
      );
      await pumpCreateRoom(
        tester,
        locale: Locale(locale),
        size: const Size(320, 568),
        textScale: 1.3,
        userId: 'u1',
        store: store,
      );
      await _tap(tester, primaryButton());
      expect(find.byKey(const Key('saved-group-use')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('Create is visible without scrolling at 360x640', (tester) async {
    await pumpCreateRoom(tester, size: const Size(360, 640));
    final button = tester.getRect(primaryButton());
    expect(button.top, greaterThanOrEqualTo(0));
    expect(button.bottom, lessThanOrEqualTo(640));
    expect(button.height, greaterThanOrEqualTo(48));
    // The form itself is longer than what is left: the bar is pinned.
    expect(
      find.byKey(const Key('setup-disabled-reason')),
      findsNothing,
      reason: 'enabled: no reason line',
    );
  });

  testWidgets('the bar stays above the keyboard at 360x640', (tester) async {
    await pumpCreateRoom(tester, size: const Size(360, 640), keyboard: 280);
    final button = tester.getRect(primaryButton());
    expect(button.bottom, lessThanOrEqualTo(640 - 280));
  });

  testWidgets('a tablet keeps the content 564 wide and centred', (
    tester,
  ) async {
    await pumpCreateRoom(tester, size: const Size(1000, 800));
    final switcher = tester.getRect(find.byType(ModeSwitch));
    expect(switcher.width, closeTo(564, 0.5));
    expect(switcher.center.dx, closeTo(500, 0.5));

    final button = tester.getRect(primaryButton());
    expect(button.width, lessThanOrEqualTo(564));
    expect(button.center.dx, closeTo(500, 0.5));
    // The bar itself spans the screen.
    expect(_bar(tester).width, 1000);

    await tester.tap(find.byKey(const Key('mode-local')));
    await tester.pump();
    await tapPrimary(tester);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byKey(const Key('roster-field-0')));
    expect(field.right - field.left, lessThan(564));
    expect(field.center.dx, closeTo(500, 40));
  });

  group('the focused row stays above the keyboard', () {
    testWidgets('while moving down with Next, 360x640 keyboard 280', (
      tester,
    ) async {
      await pumpCreateRoom(tester, size: const Size(360, 640), keyboard: 280);
      await tester.tap(find.byKey(const Key('mode-local')));
      await tester.pump();
      await tapPrimary(tester);
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await tester.ensureVisible(find.byKey(const Key('roster-add-player')));
        await tester.tap(find.byKey(const Key('roster-add-player')));
        await tester.pumpAndSettle();
      }

      await _tap(tester, find.byKey(const Key('roster-field-0')));
      for (var row = 0; row < 10; row++) {
        final field = tester.getRect(find.byKey(Key('roster-field-$row')));
        expect(
          field.bottom,
          lessThanOrEqualTo(_bar(tester).top + 0.5),
          reason: 'row $row is hidden by the bar or the keyboard',
        );
        expect(field.top, greaterThanOrEqualTo(kToolbarHeight - 0.5));
        if (row < 9) {
          await tester.testTextInput.receiveAction(TextInputAction.next);
          await tester.pumpAndSettle();
        }
      }
      expect(tester.takeException(), isNull);
    });
  });
}
