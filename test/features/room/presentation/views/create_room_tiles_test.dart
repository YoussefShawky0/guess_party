import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/presentation/views/widgets/setup_tiles.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'package:guess_party/features/room/presentation/views/widgets/category_table_scene.dart';

import 'create_room_test_support.dart';

const _rounds = 'setup-rounds';
const _hint = 'setup-hint-time';
const _players = 'setup-players';

Finder _hintChip(int seconds) => find.byKey(Key('hint-chip-$seconds'));

void main() {
  group('the tiles', () {
    testSemantics('online shows rounds, hint time and players as buttons', (
      tester,
    ) async {
      await pumpCreateRoom(tester);

      expect(tileValue(tester, _rounds), '5');
      expect(tileValue(tester, _hint), '5 min');
      expect(tileValue(tester, _players), 'Up to 10');
      for (final label in ['Rounds', 'Hint time', 'Players']) {
        expect(find.text(label), findsOneWidget);
      }

      final data = tester.getSemantics(find.byKey(const Key(_hint)));
      final flags = data.getSemanticsData();
      expect(flags.label, 'Hint time');
      expect(flags.value, '5 minutes');
      expect(flags.hasAction(SemanticsAction.tap), isTrue);
      expect(
        data.flagsCollection.isButton,
        isTrue,
        reason: 'a screen reader hears a button',
      );

      final rects = [
        for (final id in [_rounds, _hint, _players])
          tester.getRect(find.byKey(Key(id))),
      ];
      for (final rect in rects) {
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(rect.width, closeTo(rects.first.width, 0.01));
      }
    });

    testWidgets('Shared device has two tiles and no players', (tester) async {
      await pumpCreateRoom(tester);
      await tapSharedMode(tester);
      await tester.pump();

      expect(find.byKey(const Key(_rounds)), findsOneWidget);
      expect(find.byKey(const Key(_hint)), findsOneWidget);
      expect(find.byKey(const Key(_players)), findsNothing);
      expect(find.text('Players'), findsNothing);
      final a = tester.getRect(find.byKey(const Key(_rounds)));
      final b = tester.getRect(find.byKey(const Key(_hint)));
      expect(a.width, closeTo(b.width, 0.01));
    });

    testWidgets('are written in Arabic too', (tester) async {
      await pumpCreateRoom(tester, locale: const Locale('ar'));
      expect(find.text('جولات'), findsOneWidget);
      expect(find.text('وقت التلميح'), findsOneWidget);
      expect(find.text('لاعيبة'), findsOneWidget);
      expect(tileValue(tester, _hint), '5 دقايق');
      expect(tileValue(tester, _players), 'لحد 10');
    });

    testWidgets('side by side when the text fits, rows when it does not', (
      tester,
    ) async {
      Future<List<Rect>> pumpRow(double width, List<String> possible) async {
        tester.view.physicalSize = Size(width, 600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Scaffold(
              body: SetupTileRow(
                specs: [
                  for (final id in ['a', 'b', 'c'])
                    SetupTileSpec(
                      id: id,
                      label: 'X',
                      value: '1',
                      possible: possible,
                      onTap: () {},
                    ),
                ],
              ),
            ),
          ),
        );
        return [
          for (final id in ['a', 'b', 'c']) tester.getRect(find.byKey(Key(id))),
        ];
      }

      final row = await pumpRow(360, ['1', '10']);
      expect(row.map((r) => r.top).toSet(), hasLength(1));
      for (final r in row) {
        expect(r.width, closeTo(row.first.width, 0.01));
      }
      expect(row.first.width, lessThan(120));

      final rows = await pumpRow(360, ['a long value that cannot fit']);
      expect(rows.map((r) => r.left).toSet(), hasLength(1));
      for (final r in rows) {
        expect(r.width, 360);
      }
      expect(rows[1].top, greaterThan(rows[0].bottom - 1));
    });

    testWidgets('a value that changes does not change the layout', (
      tester,
    ) async {
      await pumpCreateRoom(tester, size: const Size(320, 700), textScale: 1.3);
      // Measured inside the page: opening the tile scrolls to it.
      Rect hint() => tester
          .getRect(find.byKey(const Key(_hint)))
          .shift(-tester.getTopLeft(find.byType(CategoryTableScene)));
      final before = hint();
      await openTile(tester, _hint);
      await tester.tap(_hintChip(900));
      await tester.pumpAndSettle();
      await closeSheet(tester);
      expect(tileValue(tester, _hint), '15 min');
      expect(hint().topLeft, before.topLeft);
      expect(hint().width, before.width);
    });
  });

  group('rounds', () {
    testWidgets('the sheet steps from 3 to 10 and the tile follows live', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      await openTile(tester, _rounds);

      String value() =>
          tester.widget<Text>(find.byKey(const Key('rounds-value'))).data!;
      bool enabled(String key) =>
          tester
              .widget<InkWell>(
                find.descendant(
                  of: find.byKey(Key(key)),
                  matching: find.byType(InkWell),
                ),
              )
              .onTap !=
          null;

      expect(
        find.text('Number of Rounds'),
        findsOneWidget,
        reason: 'the title',
      );
      expect(value(), '5');
      expect(
        tester.getSize(find.byKey(const Key('rounds-increase'))),
        const Size(48, 48),
      );
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('rounds-increase')));
        await tester.pump();
      }
      expect(value(), '10', reason: 'the sheet rebuilds');
      expect(tileValue(tester, _rounds), '10', reason: 'and so does the tile');
      expect(enabled('rounds-increase'), isFalse);
      expect(enabled('rounds-decrease'), isTrue);

      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(const Key('rounds-decrease')));
        await tester.pump();
      }
      expect(value(), '3');
      expect(enabled('rounds-decrease'), isFalse);
      expect(enabled('rounds-increase'), isTrue);

      await tester.tap(find.byKey(const Key('rounds-increase')));
      await tester.pump();
      await closeSheet(tester);
      expect(find.byKey(const Key('rounds-value')), findsNothing);
      await tapPrimary(tester);
      expect(rig.cubit.created.single['rounds'], 4);
    });

    testSemantics('screen readers hear the value and can adjust it', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      await openTile(tester, _rounds);
      final target = find.byKey(const Key('rounds-value'));
      final stepper = find.semantics.byAction(SemanticsAction.increase);

      var data = tester.getSemantics(target).getSemanticsData();
      expect(data.label, 'Number of Rounds');
      expect(data.value, '5 rounds');
      expect(data.hasAction(SemanticsAction.decrease), isTrue);

      tester.semantics.performAction(stepper, SemanticsAction.increase);
      await tester.pump();
      tester.semantics.performAction(stepper, SemanticsAction.increase);
      await tester.pump();
      data = tester.getSemantics(target).getSemanticsData();
      expect(data.value, '7 rounds');
      tester.semantics.performAction(stepper, SemanticsAction.decrease);
      await tester.pump();
      await closeSheet(tester);
      await tapPrimary(tester);
      expect(rig.cubit.created.single['rounds'], 6);
    });

    testSemantics('no increase is offered at the limit', (tester) async {
      await pumpCreateRoom(tester);
      await openTile(tester, _rounds);
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('rounds-increase')));
        await tester.pump();
      }
      final data = tester
          .getSemantics(find.byKey(const Key('rounds-value')))
          .getSemanticsData();
      expect(data.hasAction(SemanticsAction.increase), isFalse);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);
    });
  });

  group('hint time', () {
    testSemantics('four equal chips with the full text, 5 to 15 minutes', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      await openTile(tester, _hint);

      expect(find.text('Hint time per round'), findsOneWidget);
      final sizes = [
        for (final s in [300, 420, 600, 900]) tester.getSize(_hintChip(s)),
      ];
      expect(sizes.map((s) => s.width).toSet(), hasLength(1));
      expect(sizes.every((s) => s.height >= 48), isTrue);
      for (final text in ['5 minutes', '7 minutes', '10 minutes']) {
        expect(find.text(text), findsWidgets);
      }
      expect(find.text('15 minutes'), findsOneWidget);

      expect(
        tester.getSemantics(_hintChip(420)).getSemanticsData().label,
        '7 minutes',
      );
      expect(isSelected(tester, _hintChip(300)), isTrue);

      await tester.tap(_hintChip(420));
      await tester.pump();
      expect(isSelected(tester, _hintChip(420)), isTrue);
      expect(isSelected(tester, _hintChip(300)), isFalse);
      expect(tileValue(tester, _hint), '7 min', reason: 'live');
      await closeSheet(tester);
      await tapPrimary(tester);
      expect(rig.cubit.created.single['duration'], 420);
    });

    testWidgets('the Arabic chips read in full', (tester) async {
      await pumpCreateRoom(tester, locale: const Locale('ar'));
      await openTile(tester, _hint);
      expect(find.text('وقت التلميحات في الجولة'), findsOneWidget);
      for (final text in ['5 دقايق', '7 دقايق', '10 دقايق', '15 دقيقة']) {
        expect(find.text(text), findsWidgets, reason: text);
      }
    });

    testWidgets('short text fits four across and large text goes two by two', (
      tester,
    ) async {
      // The test font is as wide as it is tall, so a small scale stands in
      // for text that is narrow enough.
      for (final (scale, rows) in [(0.4, 1), (2.0, 2)]) {
        await pumpCreateRoom(
          tester,
          locale: const Locale('ar'),
          size: const Size(360, 640),
          textScale: scale,
        );
        await openTile(tester, _hint);
        final tops = {
          for (final s in [300, 420, 600, 900])
            tester.getRect(_hintChip(s)).top,
        };
        expect(tops, hasLength(rows), reason: 'scale $scale');
        await closeSheet(tester);
      }
    });

    for (final locale in ['en', 'ar']) {
      testWidgets('the chips fit at 320 wide, text 1.3 and 2.0 ($locale)', (
        tester,
      ) async {
        for (final scale in [1.0, 1.3, 2.0]) {
          await pumpCreateRoom(
            tester,
            locale: Locale(locale),
            size: const Size(320, 640),
            textScale: scale,
          );
          await openTile(tester, _hint);
          final rects = [
            for (final s in [300, 420, 600, 900]) tester.getRect(_hintChip(s)),
          ];
          expect(tester.takeException(), isNull, reason: 'scale $scale');
          expect(rects.map((r) => r.width).toSet(), hasLength(1));
          for (final r in rects) {
            expect(r.left, greaterThanOrEqualTo(0));
            expect(r.right, lessThanOrEqualTo(320));
          }
          if (scale == 2.0) {
            expect(
              rects.map((r) => r.top).toSet(),
              hasLength(2),
              reason: 'two by two',
            );
          }
        }
      });
    }
  });

  group('players', () {
    testWidgets('the sheet opens at 10 and steps from 4 to 10', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await openTile(tester, _players);

      String value() =>
          tester.widget<Text>(find.byKey(const Key('max-players-value'))).data!;
      expect(value(), '10');
      expect(find.text('Maximum players'), findsOneWidget);
      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('max-players-decrease')));
        await tester.pump();
      }
      expect(value(), '6');
      expect(tileValue(tester, _players), 'Up to 6');
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(const Key('max-players-decrease')));
        await tester.pump();
      }
      expect(value(), '4');
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(const Key('max-players-increase')));
        await tester.pump();
      }
      expect(value(), '10');
      await tester.tap(find.byKey(const Key('max-players-decrease')));
      await tester.pump();
      await closeSheet(tester);

      await tapPrimary(tester);
      expect(rig.cubit.created.single['players'], 9);
    });

    testWidgets('the default sends 10 players', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await tapPrimary(tester);
      expect(rig.cubit.created.single['players'], 10);
    });
  });

  group('closing a sheet keeps the value', () {
    Future<void> change(WidgetTester tester) async {
      await openTile(tester, _rounds);
      await tester.tap(find.byKey(const Key('rounds-increase')));
      await tester.pump();
    }

    testWidgets('with OK', (tester) async {
      await pumpCreateRoom(tester);
      await change(tester);
      await closeSheet(tester);
      expect(tileValue(tester, _rounds), '6');
    });

    testWidgets('with a drag down', (tester) async {
      await pumpCreateRoom(tester);
      await change(tester);
      await tester.drag(
        find.byKey(const Key('setup-sheet-ok')),
        const Offset(0, 600),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rounds-value')), findsNothing);
      expect(tileValue(tester, _rounds), '6');
    });

    testWidgets('with a tap outside', (tester) async {
      await pumpCreateRoom(tester, size: const Size(360, 800));
      await change(tester);
      await tester.tapAt(const Offset(180, 20));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rounds-value')), findsNothing);
      expect(tileValue(tester, _rounds), '6');
    });

    testWidgets('with back', (tester) async {
      await pumpCreateRoom(tester);
      await change(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('rounds-value')), findsNothing);
      expect(tileValue(tester, _rounds), '6');
      expect(
        find.byKey(const Key('mode-online')),
        findsOneWidget,
        reason: 'still on the form',
      );
    });
  });

  testWidgets('with reduced motion a sheet is in place at once', (
    tester,
  ) async {
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await pumpCreateRoom(tester);

    await tester.tap(find.byKey(const Key(_rounds)));
    await tester.pump();
    await tester.pump();
    final ok = find.byKey(const Key('setup-sheet-ok'));
    final first = tester.getRect(ok);
    await tester.pumpAndSettle();
    expect(tester.getRect(ok), first, reason: 'nothing slid in');
  });

  group('while the room is created', () {
    testWidgets('the tiles do not open a sheet', (tester) async {
      final cubit = ScriptedCubit()..hold = Completer<void>();
      await pumpCreateRoom(tester, cubit: cubit);
      await tapPrimary(tester);
      expect(tester.widget<GameButton>(primaryButton()).isLoading, isTrue);

      for (final id in [_rounds, _hint, _players]) {
        await tester.tap(find.byKey(Key(id)), warnIfMissed: false);
        // The button spins: nothing settles while the room is made.
        await tester.pump(const Duration(milliseconds: 400));
      }
      expect(find.byKey(const Key('setup-sheet-ok')), findsNothing);
      expect(
        theScene(tester).enabled,
        isFalse,
        reason: 'the category card is locked too',
      );
      expect(theStrip(tester).enabled, isFalse);

      cubit.hold!.complete();
      await tester.pumpAndSettle();
    });
  });

  group('the page', () {
    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 1.3, 2.0]) {
        for (final online in [true, false]) {
          testWidgets('fits at 320x568, text $scale, $locale, '
              '${online ? 'online' : 'shared'}', (tester) async {
            await pumpCreateRoom(
              tester,
              locale: Locale(locale),
              size: const Size(320, 568),
              textScale: scale,
            );
            if (!online) {
              await tapSharedMode(tester);
              await tester.pump();
            }
            final ids = [_rounds, _hint, if (online) _players];
            final rects = [
              for (final id in ids) tester.getRect(find.byKey(Key(id))),
            ];
            expect(tester.takeException(), isNull);
            expect(rects.map((r) => r.width).toSet(), hasLength(1));
            for (final r in rects) {
              expect(r.left, greaterThanOrEqualTo(0));
              expect(r.right, lessThanOrEqualTo(320));
              expect(r.height, greaterThanOrEqualTo(48));
            }
            if (scale == 2.0) {
              expect(
                rects.map((r) => r.width).first,
                284,
                reason: 'full-width rows',
              );
            }

            await openTile(tester, _rounds);
            expect(tester.takeException(), isNull, reason: 'rounds sheet');
            await closeSheet(tester);
            await openTile(tester, _hint);
            expect(tester.takeException(), isNull, reason: 'hint sheet');
            await closeSheet(tester);
            if (online) {
              await openTile(tester, _players);
              expect(tester.takeException(), isNull, reason: 'players sheet');
              await closeSheet(tester);
            }
          });
        }
      }
    }
  });
}
