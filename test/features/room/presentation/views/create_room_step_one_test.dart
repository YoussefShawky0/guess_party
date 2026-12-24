import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'create_room_test_support.dart';

Finder _tiles() => find.byWidgetPredicate((widget) {
  final key = widget.key;
  return key is ValueKey<String> && key.value.startsWith('category-tile-');
});

void main() {
  group('mode', () {
    testSemantics(
      'is one two-way switch of equal sides that announces itself',
      (tester) async {
        await pumpCreateRoom(tester);

        expect(find.text('Online'), findsOneWidget);
        expect(find.text('Shared device'), findsOneWidget);
        expect(
          tester.getSize(find.byKey(const Key('mode-online'))).height,
          tester.getSize(find.byKey(const Key('mode-local'))).height,
        );
        expect(
          isSelected(tester, find.byKey(const Key('mode-online'))),
          isTrue,
        );
        expect(
          isSelected(tester, find.byKey(const Key('mode-local'))),
          isFalse,
        );

        await tester.tap(find.byKey(const Key('mode-local')));
        await tester.pump();
        expect(
          isSelected(tester, find.byKey(const Key('mode-online'))),
          isFalse,
        );
        expect(isSelected(tester, find.byKey(const Key('mode-local'))), isTrue);
      },
    );

    testWidgets('says one line per mode; only Shared keeps the notice key', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      expect(
        find.text('Everyone on their own phone. 4 to 10 players.'),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('shared-device-connectivity-notice')),
        findsNothing,
      );

      await tester.tap(find.byKey(const Key('mode-local')));
      await tester.pump();
      expect(
        find.descendant(
          of: find.byKey(const Key('shared-device-connectivity-notice')),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
      expect(
        tester
            .widget<Text>(
              find.byKey(const Key('shared-device-connectivity-notice')),
            )
            .data,
        'One phone goes around. Needs internet.',
      );
      expect(find.textContaining('Everyone on their own'), findsNothing);
    });

    testWidgets('is written in Arabic too', (tester) async {
      await pumpCreateRoom(tester, locale: const Locale('ar'));
      expect(find.text('أونلاين'), findsOneWidget);
      expect(find.text('جهاز مشترك'), findsOneWidget);
      expect(
        find.text('كل واحد من موبايله. من 4 لـ 10 لاعيبة.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('mode-local')));
      await tester.pump();
      expect(find.text('موبايل واحد بيلف عليكم. لازم نت.'), findsOneWidget);
      expect(find.text('التالي: مين هيلعب؟'), findsWidgets);
    });
  });

  group('category', () {
    testSemantics('Surprise us leads and is selected by default', (
      tester,
    ) async {
      await pumpCreateRoom(tester);

      expect(_tiles(), findsNWidgets(6));
      const order = [
        'surprise',
        'football_players',
        'animals',
        'foods',
        'places',
        'clothes',
      ];
      final rects = [for (final k in order) tester.getRect(tile(k))];
      expect(rects[0].top, rects[1].top);
      expect(rects[1].top, rects[2].top);
      expect(rects[3].top, rects[4].top);
      expect(rects[3].top, greaterThan(rects[0].bottom - 1));
      expect(rects[0].left, lessThan(rects[1].left));
      expect(rects[1].left, lessThan(rects[2].left));
      expect(rects[0].width, closeTo(rects[5].width, 0.01));

      expect(isSelected(tester, tile('surprise')), isTrue);
      for (final key in order.skip(1)) {
        expect(isSelected(tester, tile(key)), isFalse);
      }
      expect(
        find.descendant(
          of: tile('surprise'),
          matching: find.byKey(const Key('category-selected-check')),
        ),
        findsOneWidget,
        reason: 'a cue that is not only colour',
      );
      for (final emoji in ['🎲', '⚽', '🐾', '🍔', '🗺️', '👕']) {
        expect(find.text(emoji), findsOneWidget);
      }
      expect(find.text('Surprise us'), findsOneWidget);
      expect(find.text('All categories (12)'), findsOneWidget);
    });

    testSemantics('emoji are decorative and left out of semantics', (
      tester,
    ) async {
      await pumpCreateRoom(tester);

      final data = tester.getSemantics(tile('animals')).getSemanticsData();
      expect(data.label, 'Animals');
      expect(data.label.contains('🐾'), isFalse);
    });

    testWidgets('tapping a tile selects it and it is what is sent', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      await tester.tap(tile('animals'));
      await tester.pump();
      await tapPrimary(tester);

      expect(rig.cubit.created.single['category'], 'animals');
      expect(rig.surprise.calls, 0);
    });

    testWidgets('categories missing on the server are skipped and refilled', (
      tester,
    ) async {
      await pumpCreateRoom(
        tester,
        query: FakeQuery(
          () async => {
            'animals': 'Animals',
            'sports': 'Sports',
            'transport': 'Transport',
            'islamic_figures': 'Islamic Figures',
            'foods': 'Foods',
            'countries': 'Countries',
          },
        ),
      );

      expect(_tiles(), findsNWidgets(6));
      for (final key in [
        'surprise',
        'animals',
        'foods',
        'sports',
        'transport',
        'islamic_figures',
      ]) {
        expect(tile(key), findsOneWidget, reason: key);
      }
      expect(tile('countries'), findsNothing);
      expect(find.text('All categories (6)'), findsOneWidget);
    });

    testSemantics(
      'All categories opens every one; a hidden pick takes the last '
      'tile',
      (tester) async {
        await pumpCreateRoom(tester);
        expect(tile('islamic_figures'), findsNothing);

        await tester.tap(find.byKey(const Key('all-categories-button')));
        await tester.pumpAndSettle();
        final sheet = find.byKey(const Key('all-categories-grid'));
        expect(sheet, findsOneWidget);
        expect(
          find.descendant(
            of: sheet,
            matching: find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'category-tile-',
                  ),
            ),
          ),
          findsNWidgets(13),
          reason: 'Surprise us and all twelve',
        );

        await tester.tap(
          find.descendant(
            of: sheet,
            matching: find.byKey(const Key('category-tile-islamic_figures')),
          ),
        );
        await tester.pumpAndSettle();

        expect(sheet, findsNothing);
        expect(_tiles(), findsNWidgets(6));
        expect(
          tile('clothes'),
          findsNothing,
          reason: 'the last tile was taken',
        );
        expect(isSelected(tester, tile('islamic_figures')), isTrue);
        final last = tester.getRect(tile('islamic_figures'));
        final others = [
          for (final k in ['places', 'foods']) tester.getRect(tile(k)),
        ];
        expect(last.left, greaterThan(others[0].left));
        expect(last.top, others[0].top);
      },
    );

    testSemantics('choosing Surprise us in the sheet works too', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await tester.tap(tile('animals'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('all-categories-button')));
      await tester.pumpAndSettle();
      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('all-categories-grid')),
          matching: tile('surprise'),
        ),
      );
      await tester.pumpAndSettle();
      expect(isSelected(tester, tile('surprise')), isTrue);
    });
  });

  group('categories loading', () {
    testWidgets('the grid area spins and Create waits', (tester) async {
      final gate = Completer<Map<String, String>>();
      await pumpCreateRoom(
        tester,
        query: FakeQuery(() => gate.future),
        settle: false,
      );

      expect(find.byKey(const Key('categories-loading')), findsOneWidget);
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);
      expect(find.text('Categories are not loaded yet'), findsOneWidget);

      gate.complete(serverCategories);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('categories-loading')), findsNothing);
      expect(_tiles(), findsNWidgets(6));
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNotNull);
    });

    testWidgets('a failure keeps the snack bar and adds an inline Retry', (
      tester,
    ) async {
      var fail = true;
      final query = FakeQuery(() async {
        if (fail) throw Exception('down');
        return serverCategories;
      });
      await pumpCreateRoom(tester, query: query);

      expect(find.byType(SnackBar), findsOneWidget);
      expect(find.byKey(const Key('categories-problem')), findsOneWidget);
      expect(find.byKey(const Key('categories-loading')), findsNothing);
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);

      fail = false;
      await tester.tap(find.byKey(const Key('categories-retry')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('categories-problem')), findsNothing);
      expect(_tiles(), findsNWidgets(6));
      expect(find.byType(SnackBar), findsNothing);
      expect(query.loads, 2);
    });

    testWidgets('the snack bar Retry still works', (tester) async {
      var fail = true;
      await pumpCreateRoom(
        tester,
        query: FakeQuery(() async {
          if (fail) throw Exception('down');
          return serverCategories;
        }),
      );
      fail = false;
      await tester.tap(find.widgetWithText(SnackBarAction, 'Retry'));
      await tester.pumpAndSettle();
      expect(_tiles(), findsNWidgets(6));
    });

    testWidgets('an empty list says so instead of spinning for ever', (
      tester,
    ) async {
      var empty = true;
      final rig = await pumpCreateRoom(
        tester,
        query: FakeQuery(() async => empty ? {} : serverCategories),
      );

      expect(find.byKey(const Key('categories-loading')), findsNothing);
      expect(
        find.text('No categories are available right now.'),
        findsOneWidget,
      );
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);

      empty = false;
      await tester.tap(find.byKey(const Key('categories-retry')));
      await tester.pumpAndSettle();
      expect(_tiles(), findsNWidgets(6));
      expect(rig.query.loads, 2);
    });
  });

  group('rounds', () {
    testWidgets('step from 3 to 10 and stop at both ends', (tester) async {
      await pumpCreateRoom(tester);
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

      expect(value(), '5');
      expect(
        tester.getSize(find.byKey(const Key('rounds-increase'))),
        const Size(48, 48),
      );
      for (var i = 0; i < 5; i++) {
        await tester.tap(find.byKey(const Key('rounds-increase')));
        await tester.pump();
      }
      expect(value(), '10');
      expect(enabled('rounds-increase'), isFalse);
      expect(enabled('rounds-decrease'), isTrue);

      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(const Key('rounds-decrease')));
        await tester.pump();
      }
      expect(value(), '3');
      expect(enabled('rounds-decrease'), isFalse);
      expect(enabled('rounds-increase'), isTrue);
    });

    testSemantics('screen readers hear the value and can adjust it', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      final target = find.byKey(const Key('rounds-value'));
      final rounds = find.semantics.byLabel('Number of Rounds');

      var data = tester.getSemantics(target).getSemanticsData();
      expect(data.label, 'Number of Rounds');
      expect(data.value, '5 rounds');
      expect(data.hasAction(SemanticsAction.increase), isTrue);
      expect(data.hasAction(SemanticsAction.decrease), isTrue);

      tester.semantics.performAction(rounds, SemanticsAction.increase);
      await tester.pump();
      tester.semantics.performAction(rounds, SemanticsAction.increase);
      await tester.pump();
      data = tester.getSemantics(target).getSemanticsData();
      expect(data.value, '7 rounds');
      tester.semantics.performAction(rounds, SemanticsAction.decrease);
      await tester.pump();
      await tapPrimary(tester);
      expect(rig.cubit.created.single['rounds'], 6);
    });

    testSemantics('no increase is offered at the limit', (tester) async {
      await pumpCreateRoom(tester);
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
    testSemantics('four equal chips of 5, 7, 10 and 15 minutes', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);

      expect(find.text('Hint time per round'), findsOneWidget);
      final sizes = [
        for (final s in [300, 420, 600, 900])
          tester.getSize(find.byKey(Key('hint-chip-$s'))),
      ];
      expect(sizes.map((s) => s.width).toSet(), hasLength(1));
      expect(sizes.every((s) => s.height >= 48), isTrue);
      expect(find.text('5 min'), findsOneWidget);
      expect(find.text('15 min'), findsOneWidget);

      final seven = tester
          .getSemantics(find.byKey(const Key('hint-chip-420')))
          .getSemanticsData();
      expect(seven.label, '7 minutes');
      expect(
        isSelected(tester, find.byKey(const Key('hint-chip-300'))),
        isTrue,
      );

      await tester.tap(find.byKey(const Key('hint-chip-420')));
      await tester.pump();
      expect(
        isSelected(tester, find.byKey(const Key('hint-chip-420'))),
        isTrue,
      );
      expect(
        isSelected(tester, find.byKey(const Key('hint-chip-300'))),
        isFalse,
      );
      await tapPrimary(tester);
      expect(rig.cubit.created.single['duration'], 420);
    });
  });

  group('more settings', () {
    testWidgets('are online only and start closed with 10 players', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      expect(find.text('More settings'), findsOneWidget);
      expect(find.byKey(const Key('max-players-value')), findsNothing);

      await tester.tap(find.byKey(const Key('more-settings-toggle')));
      await tester.pump();
      expect(
        tester.widget<Text>(find.byKey(const Key('max-players-value'))).data,
        '10',
      );
      expect(find.text('Maximum players'), findsOneWidget);

      for (var i = 0; i < 4; i++) {
        await tester.tap(find.byKey(const Key('max-players-decrease')));
        await tester.pump();
      }
      expect(
        tester.widget<Text>(find.byKey(const Key('max-players-value'))).data,
        '6',
      );
      await tapPrimary(tester);
      expect(rig.cubit.created.single['players'], 6);
    });

    testWidgets('the default sends 10 players', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await tapPrimary(tester);
      expect(rig.cubit.created.single['players'], 10);
    });

    testWidgets('stop at 4 and 10', (tester) async {
      await pumpCreateRoom(tester);
      await tester.tap(find.byKey(const Key('more-settings-toggle')));
      await tester.pump();
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(const Key('max-players-decrease')));
        await tester.pump();
      }
      expect(
        tester.widget<Text>(find.byKey(const Key('max-players-value'))).data,
        '4',
      );
      for (var i = 0; i < 9; i++) {
        await tester.tap(find.byKey(const Key('max-players-increase')));
        await tester.pump();
      }
      expect(
        tester.widget<Text>(find.byKey(const Key('max-players-value'))).data,
        '10',
      );
    });

    testWidgets('do not exist in Shared mode', (tester) async {
      await pumpCreateRoom(tester);
      await tester.tap(find.byKey(const Key('mode-local')));
      await tester.pump();
      expect(find.text('More settings'), findsNothing);
      expect(find.byKey(const Key('more-settings-toggle')), findsNothing);
    });
  });

  group('Create', () {
    testWidgets('online sends what the form shows', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await tapPrimary(tester);

      expect(rig.cubit.created, [
        {
          'category': 'places', // the stand-in for "Surprise us"
          'rounds': 5,
          'username': 'Sam',
          'players': 10,
          'duration': 300,
          'mode': 'online',
          'names': null,
          'avatars': null,
        },
      ]);
    });
  });
}
