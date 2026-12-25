import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'create_room_test_support.dart';

/// The keys of the grid in the sheet, in the order they are drawn.
List<String> _sheetKeys(WidgetTester tester) => [
  for (final element
      in find
          .descendant(
            of: find.byKey(const Key('all-categories-grid')),
            matching: find.byWidgetPredicate(
              (w) =>
                  w.key is ValueKey<String> &&
                  (w.key! as ValueKey<String>).value.startsWith(
                    'category-tile-',
                  ),
            ),
          )
          .evaluate())
    (element.widget.key! as ValueKey<String>).value.substring(14),
];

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
    testWidgets('the scene and the strip get the same choices, Surprise us '
        'first and selected', (tester) async {
      await pumpCreateRoom(tester);

      const expected = <String?>[
        null,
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
      expect(offered(tester), expected);
      expect(theScene(tester).choices.map((c) => c.key), expected);
      expect(theStrip(tester).status, CategoriesStatus.ready);
      expect(theScene(tester).status, CategoriesStatus.ready);
      expect(chosen(tester), isNull);
      expect(theScene(tester).selected, isNull);
      expect(theStrip(tester).choices.first.label, 'Surprise us');
      expect(theStrip(tester).enabled, isTrue);
    });

    testWidgets('a pick is selected everywhere and is what is sent', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      await choose(tester, 'animals');
      expect(chosen(tester), 'animals');
      expect(theScene(tester).selected, 'animals');

      await tapPrimary(tester);
      expect(rig.cubit.created.single['category'], 'animals');
      expect(rig.surprise.calls, 0);
    });

    testWidgets('the scene picks too', (tester) async {
      await pumpCreateRoom(tester);
      theScene(tester).onSelected('foods');
      await tester.pump();
      expect(chosen(tester), 'foods');
    });

    testWidgets('categories missing on the server are skipped and the rest '
        'follow in server order', (tester) async {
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

      expect(offered(tester), [
        null,
        'animals',
        'foods',
        'sports',
        'transport',
        'islamic_figures',
        'countries',
      ]);
    });

    testSemantics('All categories lists every one in the strip order', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await openAllCategories(tester);

      final sheet = find.byKey(const Key('all-categories-grid'));
      expect(sheet, findsOneWidget);
      expect(_sheetKeys(tester), [
        for (final key in offered(tester)) key ?? 'surprise',
      ]);
      expect(_sheetKeys(tester), hasLength(13));
      expect(
        tester.getSemantics(sheetTile('animals')).getSemanticsData().label,
        'Animals',
        reason: 'the drawing is decorative: the label is the text',
      );
      expect(isSelected(tester, sheetTile('surprise')), isTrue);
      expect(
        find.descendant(
          of: sheetTile('surprise'),
          matching: find.byKey(const Key('category-selected-check')),
        ),
        findsOneWidget,
        reason: 'a cue that is not only colour',
      );
      final picture = tester.widget<Image>(
        find.descendant(of: sheetTile('animals'), matching: find.byType(Image)),
      );
      expect(picture.width, 56);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a pick in the sheet closes it and selects the category', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await openAllCategories(tester);
      await tester.ensureVisible(sheetTile('islamic_figures'));
      await tester.tap(sheetTile('islamic_figures'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('all-categories-grid')), findsNothing);
      expect(chosen(tester), 'islamic_figures');
    });

    testWidgets('choosing Surprise us in the sheet works too', (tester) async {
      await pumpCreateRoom(tester);
      await choose(tester, 'animals');
      await openAllCategories(tester);
      await tester.tap(sheetTile('surprise'));
      await tester.pumpAndSettle();
      expect(chosen(tester), isNull);
    });

    testWidgets('closing the sheet without a pick keeps the category', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await choose(tester, 'animals');

      await openAllCategories(tester);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('all-categories-grid')), findsNothing);
      expect(chosen(tester), 'animals');

      await openAllCategories(tester);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('all-categories-grid')), findsNothing);
      expect(chosen(tester), 'animals');
    });
  });

  group('categories loading', () {
    testWidgets('both show loading and Create waits', (tester) async {
      final gate = Completer<Map<String, String>>();
      await pumpCreateRoom(
        tester,
        query: FakeQuery(() => gate.future),
        settle: false,
      );

      expect(theStrip(tester).status, CategoriesStatus.loading);
      expect(theScene(tester).status, CategoriesStatus.loading);
      expect(theStrip(tester).choices, isEmpty);
      theScene(tester).onShowAll();
      await tester.pump(const Duration(milliseconds: 400));
      expect(
        find.byKey(const Key('all-categories-grid')),
        findsNothing,
        reason: 'nothing to list yet',
      );
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);
      expect(find.text('Categories are not loaded yet'), findsOneWidget);

      gate.complete(serverCategories);
      await tester.pumpAndSettle();
      expect(theStrip(tester).status, CategoriesStatus.ready);
      expect(theStrip(tester).choices, hasLength(13));
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNotNull);
    });

    testWidgets('a failure says why in the card, with no snack bar, and Retry '
        'loads again', (tester) async {
      var fail = true;
      final retry = Completer<Map<String, String>>();
      final query = FakeQuery(() async {
        if (fail) throw Exception('down');
        return retry.future;
      });
      await pumpCreateRoom(tester, query: query);

      expect(find.byType(SnackBar), findsNothing);
      expect(theScene(tester).status, CategoriesStatus.failed);
      expect(theStrip(tester).status, CategoriesStatus.failed);
      expect(
        theScene(tester).failureMessage,
        'Failed to load categories. Please try again.',
      );
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);

      fail = false;
      theScene(tester).onRetry();
      await tester.pump();
      expect(theScene(tester).status, CategoriesStatus.loading);
      retry.complete(serverCategories);
      await tester.pumpAndSettle();
      expect(theScene(tester).status, CategoriesStatus.ready);
      expect(theScene(tester).failureMessage, isNull);
      expect(find.byType(SnackBar), findsNothing);
      expect(query.loads, 2);
    });

    testWidgets('being offline is said as such', (tester) async {
      await pumpCreateRoom(
        tester,
        query: FakeQuery(() async => throw const SocketException('offline')),
      );
      expect(theScene(tester).status, CategoriesStatus.failed);
      expect(
        theScene(tester).failureMessage,
        'No internet connection. Check your network and try again.',
      );
    });

    testWidgets('an empty list is its own status and Retry loads again', (
      tester,
    ) async {
      var empty = true;
      final rig = await pumpCreateRoom(
        tester,
        query: FakeQuery(() async => empty ? {} : serverCategories),
      );

      expect(theScene(tester).status, CategoriesStatus.empty);
      expect(theStrip(tester).status, CategoriesStatus.empty);
      expect(theScene(tester).choices, isEmpty);
      expect(find.byType(SnackBar), findsNothing);
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);

      empty = false;
      theScene(tester).onRetry();
      await tester.pumpAndSettle();
      expect(theScene(tester).status, CategoriesStatus.ready);
      expect(rig.query.loads, 2);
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
