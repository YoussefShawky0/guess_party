import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'create_room_test_support.dart';

Finder _field(int i) => find.byKey(Key('roster-field-$i'));
Finder _fields() => find.byWidgetPredicate(
  (w) =>
      w.key is ValueKey<String> &&
      (w.key! as ValueKey<String>).value.startsWith('roster-field-'),
);

String _text(WidgetTester tester, int i) =>
    tester.widget<TextField>(_field(i)).controller!.text;

bool _focused(WidgetTester tester, int i) =>
    tester.widget<TextField>(_field(i)).focusNode!.hasFocus;

String? _reason(WidgetTester tester) {
  final finder = find.byKey(const Key('setup-disabled-reason'));
  return finder.evaluate().isEmpty ? null : tester.widget<Text>(finder).data;
}

bool _startEnabled(WidgetTester tester) =>
    tester.widget<GameButton>(primaryButton()).onPressed != null;

Future<void> _pickAvatar(WidgetTester tester, int row, String id) async {
  await tester.tap(find.byKey(Key('local-avatar-$row')));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(Key('avatar-option-$id')));
  await tester.pumpAndSettle();
}

const _group = LocalGroup(
  names: ['Kim', 'Sara', 'Ali', 'Mona'],
  avatarIds: ['a25', 'a05', null, 'a02'],
);

void main() {
  group('the two steps', () {
    testWidgets('Next opens "Who is playing?" with four empty rows', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await tester.tap(find.byKey(const Key('mode-local')));
      await tester.pump();
      expect(find.text('Next: who is playing?'), findsWidgets);
      await tapPrimary(tester);
      await tester.pumpAndSettle();

      expect(find.text('Who is playing?'), findsOneWidget);
      expect(
        find.byKey(const Key('mode-online')),
        findsNothing,
        reason: 'step 1 is gone',
      );
      expect(_fields(), findsNWidgets(4));
      expect(find.text('Start game'), findsOneWidget);
      expect(find.text('Player 1 name'), findsOneWidget);
      expect(find.text('Add player'), findsOneWidget);
    });

    testWidgets('system back returns to step 1 and keeps what was typed', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob']);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('mode-online')),
        findsOneWidget,
        reason: 'step 1',
      );
      expect(find.text('Next: who is playing?'), findsWidgets);
      expect(_fields(), findsNothing);
      expect(rig.router.state.matchedLocation, '/', reason: 'same route');

      await tapPrimary(tester);
      await tester.pumpAndSettle();
      expect(_text(tester, 0), 'Ann');
      expect(_text(tester, 1), 'Bob');
    });

    testWidgets('the header arrow does the same', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      await typeNames(tester, ['Ann']);

      await tester.tap(rosterBackButton());
      await tester.pumpAndSettle();
      expect(
        find.byKey(const Key('mode-online')),
        findsOneWidget,
        reason: 'step 1',
      );

      await tapPrimary(tester);
      await tester.pumpAndSettle();
      expect(_text(tester, 0), 'Ann');
    });

    testWidgets('switching the mode keeps the names', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy']);
      await tester.tap(rosterBackButton());
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('mode-online')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('mode-local')));
      await tester.pump();
      await tapPrimary(tester);
      await tester.pumpAndSettle();

      expect(_text(tester, 0), 'Ann');
      expect(_text(tester, 2), 'Cy');
    });
  });

  group('rows', () {
    testWidgets('grow from 4 to 10 and then offer no more', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);

      for (var i = 0; i < 6; i++) {
        await tester.ensureVisible(find.byKey(const Key('roster-add-player')));
        await tester.tap(find.byKey(const Key('roster-add-player')));
        await tester.pumpAndSettle();
      }
      expect(_fields(), findsNWidgets(10));
      expect(find.byKey(const Key('roster-add-player')), findsNothing);
      expect(_focused(tester, 9), isTrue, reason: 'the new row is ready');
    });

    testWidgets('x removes a row only while more than four exist', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      await tester.tap(find.byKey(const Key('roster-add-player')));
      await tester.pumpAndSettle();
      expect(_fields(), findsNWidgets(5));
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee', 'Eve']);

      await tester.tap(find.byKey(const Key('roster-remove-4')));
      await tester.pumpAndSettle();
      expect(_fields(), findsNWidgets(4));

      // With four left it only clears.
      await tester.tap(find.byKey(const Key('roster-remove-1')));
      await tester.pumpAndSettle();
      expect(_fields(), findsNWidgets(4));
      expect(_text(tester, 1), '');
      expect(_text(tester, 0), 'Ann');
      expect(_text(tester, 2), 'Cy');
    });

    testWidgets('removing a middle row keeps every other name and avatar', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(tester);
      await goToRoster(tester);
      await tester.tap(find.byKey(const Key('roster-add-player')));
      await tester.pumpAndSettle();
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee', 'Eve']);
      await _pickAvatar(tester, 2, 'a24');

      await tester.tap(find.byKey(const Key('roster-remove-1')));
      await tester.pumpAndSettle();
      expect(
        [for (var i = 0; i < 4; i++) _text(tester, i)],
        ['Ann', 'Cy', 'Dee', 'Eve'],
      );

      await tapPrimary(tester);
      final sent = rig.cubit.created.single;
      expect(sent['names'], ['Ann', 'Cy', 'Dee', 'Eve']);
      expect(sent['avatars'], ['a01', 'a24', 'a22', 'a05']);
    });
  });

  group('keyboard', () {
    testWidgets('Next goes to the next row and Done on the last one tries '
        'to start', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      expect(
        tester.widget<TextField>(_field(0)).textInputAction,
        TextInputAction.next,
      );
      expect(
        tester.widget<TextField>(_field(3)).textInputAction,
        TextInputAction.done,
      );

      await tester.enterText(_field(0), 'A');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_focused(tester, 1), isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_focused(tester, 2), isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pump();
      expect(_focused(tester, 3), isTrue);

      // The one-letter name of row 1 is a problem, but it has been left.
      expect(find.text('This name is too short'), findsOneWidget);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(_focused(tester, 3), isFalse);
    });
  });

  group('errors', () {
    testWidgets('too short shows only after leaving the field', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);

      await tester.tap(_field(0));
      await tester.enterText(_field(0), 'A');
      await tester.pump();
      expect(find.text('This name is too short'), findsNothing);

      await tester.tap(_field(1));
      await tester.pump();
      expect(find.byKey(const Key('roster-error-0')), findsOneWidget);
      expect(find.text('This name is too short'), findsOneWidget);
    });

    testWidgets('too long shows after leaving the field', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      await tester.tap(_field(0));
      await tester.enterText(_field(0), 'Alexander The Great');
      await tester.pump();
      expect(find.text('This name is too long'), findsNothing);
      await tester.tap(_field(1));
      await tester.pump();
      expect(find.text('This name is too long'), findsOneWidget);
    });

    testWidgets('a duplicate shows at once, under the second row', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      await tester.tap(_field(1));
      await typeNames(tester, ['Ann', 'ann']);

      expect(find.byKey(const Key('roster-error-1')), findsOneWidget);
      expect(find.byKey(const Key('roster-error-0')), findsNothing);
      expect(find.text('Another player already has this name'), findsOneWidget);
    });

    testWidgets('trying to start shows every problem', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'D']);
      expect(find.text('This name is too short'), findsNothing);

      await tester.tap(primaryButton());
      await tester.pump();
      expect(find.text('This name is too short'), findsOneWidget);
      expect(rig.cubit.created, isEmpty);
    });
  });

  group('the Start bar', () {
    testWidgets('says what is missing, in plain English', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      expect(_startEnabled(tester), isFalse);
      expect(_reason(tester), '4 more player names needed');

      await typeNames(tester, ['Ann', 'Bob', 'Cy']);
      expect(_reason(tester), '1 more player name needed');
      expect(_startEnabled(tester), isFalse);
    });

    testWidgets('says what is missing in Arabic with the right plural', (
      tester,
    ) async {
      await pumpCreateRoom(tester, locale: const Locale('ar'));
      await goToRoster(tester);
      expect(find.text('ابدأ اللعبة'), findsOneWidget);
      expect(_reason(tester), 'فاضل 4 أسامي');
      await typeNames(tester, ['Ann']);
      expect(_reason(tester), 'فاضل 3 أسامي');
      await typeNames(tester, ['', 'Bob']);
      expect(_reason(tester), 'فاضل اسمين');
      await typeNames(tester, ['', '', 'Cy']);
      expect(_reason(tester), 'فاضل اسم لاعب واحد');
    });

    testWidgets('asks to fix the marked names instead', (tester) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'D']);
      expect(_reason(tester), '1 more player name needed');

      await tester.tap(_field(0));
      await tester.pump();
      expect(_reason(tester), 'Fix the marked names');
    });

    testWidgets('a duplicate name blocks Start', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'ann']);

      expect(_startEnabled(tester), isFalse);
      expect(_reason(tester), 'Fix the marked names');
      await tester.tap(primaryButton());
      await tester.pump();
      expect(rig.cubit.created, isEmpty);
    });

    testWidgets('four good names turn it on and the line goes away', (
      tester,
    ) async {
      await pumpCreateRoom(tester);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee']);

      expect(_startEnabled(tester), isTrue);
      expect(_reason(tester), isNull);
    });
  });

  group('Start', () {
    testWidgets('drops blank rows, sends their number as the maximum and '
        'puts the first name first', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await goToRoster(tester);
      await tester.tap(find.byKey(const Key('roster-add-player')));
      await tester.pumpAndSettle();
      await typeNames(tester, ['Ann', '', 'Bob', 'Cy', 'Dee']);
      await tapPrimary(tester);

      expect(rig.cubit.created.single, {
        'category': 'places',
        'rounds': 5,
        'username': 'Sam',
        'players': 4,
        'duration': 300,
        'mode': 'local',
        'names': ['Ann', 'Bob', 'Cy', 'Dee'],
        'avatars': ['a01', 'a15', 'a22', 'a05'],
      });
    });

    testWidgets('ten names send ten', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await goToRoster(tester);
      for (var i = 0; i < 6; i++) {
        await tester.tap(find.byKey(const Key('roster-add-player')));
        await tester.pumpAndSettle();
      }
      await typeNames(tester, [for (var i = 0; i < 10; i++) 'Player${i + 1}']);
      await tapPrimary(tester);
      expect(rig.cubit.created.single['players'], 10);
    });

    testWidgets('a Shared rematch fills the rows and calls createRematch', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(
        tester,
        rematch: const RematchSeed(
          previousRoomId: 'old',
          gameMode: 'local',
          category: 'animals',
          maxRounds: 3,
          maxPlayers: 4,
          roundDuration: 300,
          localNames: ['Sam', 'Ann', 'Bob', 'Cy'],
          localAvatarIds: ['a05', null, 'a07', 'bogus'],
        ),
      );
      expect(find.text('Next: who is playing?'), findsWidgets);
      await tapPrimary(tester);
      await tester.pumpAndSettle();
      expect(_text(tester, 1), 'Ann');
      await tapPrimary(tester);

      expect(rig.cubit.created, isEmpty);
      expect(rig.cubit.rematches.single['names'], ['Sam', 'Ann', 'Bob', 'Cy']);
      expect(rig.cubit.rematches.single['avatars'], [
        'a05',
        'a08',
        'a07',
        'a22',
      ]);
      expect(rig.cubit.rematches.single['players'], 4);
    });
  });

  group('same group as last time', () {
    FakeSetupStore saved() =>
        FakeSetupStore(const SavedRoomSetup(lastMode: 'local', group: _group));

    testWidgets('lists the names; tapping fills the rows', (tester) async {
      final rig = await pumpCreateRoom(tester, userId: 'u1', store: saved());
      await tapPrimary(tester);
      await tester.pumpAndSettle();

      expect(find.text('Same group as last time?'), findsOneWidget);
      expect(find.text('Kim, Sara, Ali, Mona'), findsOneWidget);

      await tester.tap(find.byKey(const Key('saved-group-use')));
      await tester.pumpAndSettle();
      expect(
        [for (var i = 0; i < 4; i++) _text(tester, i)],
        ['Kim', 'Sara', 'Ali', 'Mona'],
      );
      expect(find.text('Same group as last time?'), findsNothing);

      // 'a25' belongs to a pack this phone does not own: the seat's own
      // default instead. Free avatars and gaps behave as before.
      await tapPrimary(tester);
      expect(rig.cubit.created.single['avatars'], ['a01', 'a05', 'a15', 'a02']);
      expect(rig.store.forgets, isEmpty);
    });

    testWidgets('Forget forgets it and hides the card', (tester) async {
      final rig = await pumpCreateRoom(tester, userId: 'u1', store: saved());
      await goToRoster(tester);
      await tester.tap(find.byKey(const Key('saved-group-forget')));
      await tester.pumpAndSettle();

      expect(rig.store.forgets, ['u1']);
      expect(find.text('Same group as last time?'), findsNothing);
      expect(_text(tester, 0), '');
    });

    testWidgets('a longer group adds rows', (tester) async {
      final store = FakeSetupStore(
        const SavedRoomSetup(
          lastMode: 'local',
          group: LocalGroup(
            names: ['A1', 'B2', 'C3', 'D4', 'E5', 'F6'],
            avatarIds: [null, null, null, null, null, null],
          ),
        ),
      );
      await pumpCreateRoom(tester, userId: 'u1', store: store);
      await tapPrimary(tester);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('saved-group-use')));
      await tester.pumpAndSettle();
      expect(_fields(), findsNWidgets(6));
    });

    testWidgets('is hidden once any row has a name', (tester) async {
      await pumpCreateRoom(tester, userId: 'u1', store: saved());
      await goToRoster(tester);
      expect(find.text('Same group as last time?'), findsOneWidget);
      await typeNames(tester, ['Ann']);
      expect(find.text('Same group as last time?'), findsNothing);
    });

    testWidgets('is hidden on a rematch', (tester) async {
      await pumpCreateRoom(
        tester,
        userId: 'u1',
        store: saved(),
        rematch: const RematchSeed(
          previousRoomId: 'old',
          gameMode: 'local',
          category: 'animals',
          maxRounds: 3,
          maxPlayers: 4,
          roundDuration: 300,
          localNames: [],
          localAvatarIds: [],
        ),
      );
      await tapPrimary(tester);
      await tester.pumpAndSettle();
      expect(find.text('Who is playing?'), findsOneWidget);
      expect(find.text('Same group as last time?'), findsNothing);
    });

    testWidgets('is not there when no group was saved', (tester) async {
      await pumpCreateRoom(tester, userId: 'u1');
      await goToRoster(tester);
      expect(find.text('Same group as last time?'), findsNothing);
    });

    testWidgets('is written in Arabic too', (tester) async {
      await pumpCreateRoom(
        tester,
        locale: const Locale('ar'),
        userId: 'u1',
        store: saved(),
      );
      await tapPrimary(tester);
      await tester.pumpAndSettle();
      expect(find.text('نفس الشلة اللي فاتت؟'), findsOneWidget);
      expect(find.text('امسحها'), findsOneWidget);
      expect(find.text('Kim، Sara، Ali، Mona'), findsOneWidget);
    });
  });
}
