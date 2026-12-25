// Waiting for the join: every test here looks for a key that only the real
// CategoryTableScene or CategoryStrip draws. Against the empty shells they
// fail on purpose; they must pass once the two halves are put together.
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'create_room_test_support.dart';

Finder _byKey(String key) => find.byKey(Key(key));

void main() {
  group('the strip', () {
    testSemantics('has a tile for every choice and marks the chosen one', (
      tester,
    ) async {
      await pumpCreateRoom(tester);

      for (final key in offered(tester)) {
        expect(tile(key ?? 'surprise'), findsOneWidget, reason: '$key');
      }
      expect(isSelected(tester, tile('surprise')), isTrue);
      expect(isSelected(tester, tile('animals')), isFalse);
      expect(
        tester.getSemantics(tile('animals')).getSemanticsData().label,
        'Animals',
      );
    });

    testWidgets('a tap picks and is what is sent', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await tester.ensureVisible(tile('animals'));
      await tester.tap(tile('animals'));
      await tester.pump();
      expect(chosen(tester), 'animals');

      await tapPrimary(tester);
      expect(rig.cubit.created.single['category'], 'animals');
      expect(rig.surprise.calls, 0);
    });

    testWidgets('a tap on Surprise us after a pick asks for a new surprise', (
      tester,
    ) async {
      final cubit = ScriptedCubit()..outcomes.add(networkError);
      final rig = await pumpCreateRoom(
        tester,
        cubit: cubit,
        surprise: FakeSurprise(['places', 'foods']),
      );

      await tapPrimary(tester);
      await tester.tap(tile('animals'));
      await tester.pump();
      await tester.tap(tile('surprise'));
      await tester.pump();
      await tapPrimary(tester);

      expect(rig.surprise.calls, 2);
      expect(cubit.created.map((c) => c['category']), ['places', 'foods']);
    });

    testWidgets('a sheet pick shows in the strip', (tester) async {
      await pumpCreateRoom(tester);
      await tester.tap(_byKey('all-categories-button'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(sheetTile('islamic_figures'));
      await tester.tap(sheetTile('islamic_figures'));
      await tester.pumpAndSettle();

      expect(chosen(tester), 'islamic_figures');
      expect(isSelected(tester, tile('islamic_figures')), isTrue);
    });
  });

  group('the card', () {
    testWidgets('shows the chosen category and the arrows walk the list', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      expect(_byKey('category-card'), findsOneWidget);
      expect(find.text('Surprise us'), findsWidgets);

      await tester.tap(_byKey('category-next'));
      await tester.pumpAndSettle();
      expect(chosen(tester), offered(tester)[1]);

      await tester.tap(_byKey('category-previous'));
      await tester.pumpAndSettle();
      expect(chosen(tester), isNull);
    });

    testSemantics('the arrows are at least 48 and named', (tester) async {
      await pumpCreateRoom(tester);
      for (final key in ['category-next', 'category-previous']) {
        final size = tester.getSize(_byKey(key));
        expect(size.width, greaterThanOrEqualTo(48));
        expect(size.height, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getSemantics(_byKey('category-next')).getSemanticsData().label,
        'Next category',
      );
      expect(
        tester
            .getSemantics(_byKey('category-previous'))
            .getSemanticsData()
            .label,
        'Previous category',
      );
    });

    testWidgets('All categories (12) opens the sheet', (tester) async {
      await pumpCreateRoom(tester);
      expect(find.text('All categories (12)'), findsOneWidget);
      await tester.tap(_byKey('all-categories-button'));
      await tester.pumpAndSettle();
      expect(_byKey('all-categories-grid'), findsOneWidget);
    });
  });

  group('loading and trouble', () {
    testWidgets('categories-loading shows while the list is on its way', (
      tester,
    ) async {
      final gate = Completer<Map<String, String>>();
      await pumpCreateRoom(
        tester,
        query: FakeQuery(() => gate.future),
        settle: false,
      );
      expect(_byKey('categories-loading'), findsOneWidget);

      gate.complete(serverCategories);
      await tester.pumpAndSettle();
      expect(_byKey('categories-loading'), findsNothing);
    });

    testWidgets('a failure shows the problem card; Retry loads again', (
      tester,
    ) async {
      var fail = true;
      final query = FakeQuery(() async {
        if (fail) throw Exception('down');
        return serverCategories;
      });
      await pumpCreateRoom(tester, query: query);

      expect(_byKey('categories-problem'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);
      fail = false;
      await tester.tap(_byKey('categories-retry'));
      await tester.pumpAndSettle();
      expect(_byKey('categories-problem'), findsNothing);
      expect(query.loads, 2);
      expect(theScene(tester).choices, isNotEmpty);
    });

    testWidgets('an empty list says so in the problem card', (tester) async {
      await pumpCreateRoom(tester, query: FakeQuery(() async => {}));
      expect(_byKey('categories-problem'), findsOneWidget);
      expect(
        find.text('No categories are available right now.'),
        findsOneWidget,
      );
    });
  });
}
