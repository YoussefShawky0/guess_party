import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'create_room_test_support.dart';

const _saved = SavedRoomSetup(
  lastMode: 'local',
  online: RoomSettings(
    category: 'animals',
    rounds: 7,
    hintSeconds: 420,
    maxPlayers: 6,
  ),
  local: RoomSettings(category: 'foods', rounds: 4, hintSeconds: 600),
  lastCategory: 'places',
);

String _rounds(WidgetTester tester) => tileValue(tester, 'setup-rounds');

String _hint(WidgetTester tester) => tileValue(tester, 'setup-hint-time');

/// Changes a value in the sheet behind its tile, then closes the sheet.
Future<void> _inSheet(
  WidgetTester tester,
  String tileId,
  Future<void> Function() change,
) async {
  await openTile(tester, tileId);
  await change();
  await closeSheet(tester);
}

void main() {
  group('saved setup', () {
    testSemantics('opens in the last mode with that mode\'s settings', (
      tester,
    ) async {
      final store = FakeSetupStore(_saved);
      await pumpCreateRoom(tester, userId: 'u1', store: store);

      expect(store.loads, ['u1']);
      expect(isSelected(tester, find.byKey(const Key('mode-local'))), isTrue);
      expect(_rounds(tester), '4');
      expect(_hint(tester), '10 min');
      expect(chosen(tester), 'foods');
      expect(find.text('Next: who is playing?'), findsWidgets);
    });

    testSemantics('each mode keeps its own settings; a chosen category '
        'carries over', (tester) async {
      await pumpCreateRoom(tester, userId: 'u1', store: FakeSetupStore(_saved));

      await tester.tap(find.byKey(const Key('mode-online')));
      await tester.pump();
      expect(_rounds(tester), '7');
      expect(_hint(tester), '7 min');
      expect(chosen(tester), 'animals', reason: 'its own');
      expect(tileValue(tester, 'setup-players'), 'Up to 6');

      await _inSheet(tester, 'setup-rounds', () async {
        await tester.tap(find.byKey(const Key('rounds-increase')));
        await tester.pump();
      });
      await choose(tester, 'places');
      await tapSharedMode(tester);
      await tester.pump();

      expect(_rounds(tester), '4', reason: 'Shared kept its own rounds');
      expect(
        chosen(tester),
        'places',
        reason: 'the category the player chose here carries over',
      );
      await tester.tap(find.byKey(const Key('mode-online')));
      await tester.pump();
      expect(_rounds(tester), '8');
    });

    testSemantics('a saved category that is no longer active is Surprise us', (
      tester,
    ) async {
      final store = FakeSetupStore(
        const SavedRoomSetup(
          lastMode: 'online',
          online: RoomSettings(category: 'retired'),
        ),
      );
      await pumpCreateRoom(tester, userId: 'u1', store: store);
      expect(chosen(tester), isNull);
    });

    testWidgets('a mode that restores its draft category until the player '
        'chose one here', (tester) async {
      await pumpCreateRoom(tester, userId: 'u1', store: FakeSetupStore(_saved));
      expect(chosen(tester), 'foods');
      await tester.tap(find.byKey(const Key('mode-online')));
      await tester.pump();
      expect(chosen(tester), 'animals', reason: 'online remembers its own');
      await tapSharedMode(tester);
      await tester.pump();
      expect(chosen(tester), 'foods');
    });

    testWidgets('nothing saved: online, defaults', (tester) async {
      await pumpCreateRoom(tester, userId: 'u1');
      expect(_rounds(tester), '5');
      expect(find.byKey(const Key('mode-online')), findsOneWidget);
      expect(find.byKey(const Key('setup-players')), findsOneWidget);
    });

    testWidgets('the form waits for the store, then gives up after a second', (
      tester,
    ) async {
      final store = FakeSetupStore()..slow = Completer<SavedRoomSetup>();
      await pumpCreateRoom(tester, userId: 'u1', store: store, settle: false);

      expect(
        find.byKey(const Key('create-room-setup-loading')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('setup-rounds')), findsNothing);
      expect(theScene(tester).status, CategoriesStatus.loading);
      expect(theStrip(tester).status, CategoriesStatus.loading);
      expect(
        find.descendant(
          of: find.byKey(const Key('create-room-setup-loading')),
          matching: find.byKey(const Key('mode-online')),
        ),
        findsOneWidget,
        reason: 'only the unseen stand-in that holds the room',
      );
      expect(find.byKey(const Key('mode-online')), findsOneWidget);
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);

      await tester.pump(const Duration(milliseconds: 900));
      expect(
        find.byKey(const Key('create-room-setup-loading')),
        findsOneWidget,
      );

      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      expect(find.byKey(const Key('create-room-setup-loading')), findsNothing);
      expect(_rounds(tester), '5', reason: 'defaults');

      // A late answer changes nothing.
      store.slow!.complete(_saved);
      await tester.pump();
      expect(_rounds(tester), '5');
      expect(find.byKey(const Key('mode-online')), findsOneWidget);
    });

    testWidgets('a broken store means the defaults', (tester) async {
      final store = FakeSetupStore(_saved)..failLoad = true;
      await pumpCreateRoom(tester, userId: 'u1', store: store);
      expect(_rounds(tester), '5');
      expect(tester.takeException(), isNull);
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNotNull);
    });

    testWidgets('without a user nothing is loaded', (tester) async {
      final store = FakeSetupStore(_saved);
      await pumpCreateRoom(tester, store: store);
      expect(store.loads, isEmpty);
      expect(_rounds(tester), '5');
    });
  });

  group('rematch', () {
    const seed = RematchSeed(
      previousRoomId: 'old',
      gameMode: 'online',
      category: 'foods',
      maxRounds: 7,
      maxPlayers: 6,
      roundDuration: 420,
    );

    testSemantics('wins over the saved setup and keeps the mode locked', (
      tester,
    ) async {
      final store = FakeSetupStore(_saved);
      final rig = await pumpCreateRoom(
        tester,
        userId: 'u1',
        store: store,
        rematch: seed,
        username: 'شرموطه',
      );

      expect(find.text('Play Again'), findsOneWidget);
      expect(_rounds(tester), '7');
      expect(_hint(tester), '7 min');
      expect(chosen(tester), 'foods');
      expect(isSelected(tester, find.byKey(const Key('mode-online'))), isTrue);
      expect(tileValue(tester, 'setup-players'), 'Up to 6');

      await tester.tap(
        find.byKey(const Key('mode-local')),
        warnIfMissed: false,
      );
      await tester.pump();
      expect(isSelected(tester, find.byKey(const Key('mode-online'))), isTrue);
      expect(
        find.ancestor(
          of: find.byKey(const Key('mode-online')),
          matching: find.byWidgetPredicate(
            (w) => w is Opacity && w.opacity < 1,
          ),
        ),
        findsOneWidget,
        reason: 'dimmed',
      );

      await tapPrimary(tester);
      expect(rig.cubit.rematches.single['username'], 'Player');
      expect(rig.cubit.rematches.single['category'], 'foods');
      expect(rig.cubit.rematches.single['rounds'], 7);
      expect(rig.cubit.rematches.single['players'], 6);
    });

    testWidgets('a rematch category that is gone becomes Surprise us, not '
        'the first one', (tester) async {
      final rig = await pumpCreateRoom(
        tester,
        rematch: const RematchSeed(
          previousRoomId: 'old',
          gameMode: 'online',
          category: 'gone',
          maxRounds: 3,
          maxPlayers: 4,
          roundDuration: 300,
        ),
      );
      await tapPrimary(tester);
      expect(rig.surprise.calls, 1);
      expect(rig.surprise.exceptions, ['gone']);
      expect(rig.cubit.rematches.single['category'], 'places');
    });

    testWidgets('values outside the options are handed on unchanged', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(
        tester,
        rematch: const RematchSeed(
          previousRoomId: 'old',
          gameMode: 'online',
          category: 'animals',
          maxRounds: 3,
          maxPlayers: 4,
          roundDuration: 60,
        ),
      );
      await tapPrimary(tester);
      expect(rig.cubit.rematches.single['duration'], 60);
    });
  });

  group('Surprise us', () {
    testWidgets('is picked at the first Create, avoiding the last category', (
      tester,
    ) async {
      final rig = await pumpCreateRoom(
        tester,
        userId: 'u1',
        store: FakeSetupStore(
          const SavedRoomSetup(lastMode: 'online', lastCategory: 'animals'),
        ),
      );
      expect(rig.surprise.calls, 0, reason: 'not before Create');

      await tapPrimary(tester);
      expect(rig.surprise.calls, 1);
      expect(rig.surprise.exceptions, ['animals']);
      expect(rig.surprise.pools.single, serverCategories.keys.toList());
    });

    testWidgets('stays the same on a retry after an error', (tester) async {
      final cubit = ScriptedCubit()..outcomes.add(networkError);
      final rig = await pumpCreateRoom(
        tester,
        cubit: cubit,
        surprise: FakeSurprise(['places', 'foods']),
      );

      await tapPrimary(tester);
      expect(find.byType(SnackBar), findsOneWidget);
      await tapPrimary(tester);

      expect(
        rig.surprise.calls,
        1,
        reason: 'a second pick would be a second room',
      );
      expect(cubit.created.map((c) => c['category']), ['places', 'places']);
      expect(find.text('waiting'), findsOneWidget);
    });

    testWidgets('is chosen again once the player taps a tile', (tester) async {
      final cubit = ScriptedCubit()..outcomes.add(networkError);
      final rig = await pumpCreateRoom(
        tester,
        cubit: cubit,
        surprise: FakeSurprise(['places', 'foods']),
      );

      await tapPrimary(tester);
      await choose(tester, 'animals');
      await choose(tester, null);
      await tapPrimary(tester);

      expect(rig.surprise.calls, 2);
      expect(cubit.created.map((c) => c['category']), ['places', 'foods']);
    });

    testWidgets('a picked category never asks for a surprise', (tester) async {
      final rig = await pumpCreateRoom(tester);
      await choose(tester, 'clothes');
      await tapPrimary(tester);
      expect(rig.surprise.calls, 0);
      expect(rig.cubit.created.single['category'], 'clothes');
    });
  });

  testWidgets('Online creation substitutes a blocked saved name', (
    tester,
  ) async {
    final rig = await pumpCreateRoom(tester, username: 'شرموطه');
    await tapPrimary(tester);
    expect(rig.cubit.created.single['username'], 'Player');
  });

  group('after the room exists', () {
    testWidgets('online: saves the setup without waiting and goes to the '
        'waiting room', (tester) async {
      final store = FakeSetupStore();
      final rig = await pumpCreateRoom(tester, userId: 'u1', store: store);
      await choose(tester, 'animals');
      await _inSheet(tester, 'setup-hint-time', () async {
        await tester.tap(find.byKey(const Key('hint-chip-900')));
        await tester.pump();
      });
      await tapPrimary(tester);
      await tester.pumpAndSettle();

      expect(find.text('waiting'), findsOneWidget);
      expect(rig.cubit.created.single['username'], 'Sam');
      expect(rig.waitingExtras, [null]);
      expect(store.saves, hasLength(1));
      final save = store.saves.single;
      expect(save['user'], 'u1');
      expect(save['mode'], 'online');
      expect(
        save['settings'],
        const RoomSettings(
          category: 'animals',
          rounds: 5,
          hintSeconds: 900,
          maxPlayers: 10,
        ),
      );
      expect(save['played'], 'animals');
      expect(save['group'], isNull);
    });

    testWidgets('Surprise us is saved as no category, with what was played', (
      tester,
    ) async {
      final store = FakeSetupStore();
      await pumpCreateRoom(tester, userId: 'u1', store: store);
      await tapPrimary(tester);
      await tester.pumpAndSettle();

      final save = store.saves.single;
      expect((save['settings'] as RoomSettings).category, isNull);
      expect(save['played'], 'places');
    });

    testWidgets('a store that fails to save changes nothing', (tester) async {
      final store = FakeSetupStore()..failSave = true;
      await pumpCreateRoom(tester, userId: 'u1', store: store);
      await tapPrimary(tester);
      await tester.pumpAndSettle();

      expect(find.text('waiting'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('without a user nothing is saved', (tester) async {
      final store = FakeSetupStore();
      await pumpCreateRoom(tester, store: store);
      await tapPrimary(tester);
      await tester.pumpAndSettle();
      expect(store.saves, isEmpty);
      expect(find.text('waiting'), findsOneWidget);
    });

    testWidgets('an error saves nothing', (tester) async {
      final store = FakeSetupStore();
      final cubit = ScriptedCubit()..outcomes.add(networkError);
      await pumpCreateRoom(tester, userId: 'u1', store: store, cubit: cubit);
      await tapPrimary(tester);
      expect(store.saves, isEmpty);
      expect(find.text('waiting'), findsNothing);
    });

    testWidgets('Shared: saves the group, starts the session, counts down', (
      tester,
    ) async {
      final store = FakeSetupStore();
      final rig = await pumpCreateRoom(tester, userId: 'u1', store: store);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee']);
      await tapPrimary(tester);
      await tester.pumpAndSettle();

      expect(find.text('countdown'), findsOneWidget);
      expect(rig.cubit.startedSessions, ['new-room']);
      final save = store.saves.single;
      expect(save['mode'], 'local');
      expect(save['played'], 'places');
      final group = save['group'] as LocalGroup;
      expect(group.names, ['Ann', 'Bob', 'Cy', 'Dee']);
      expect(group.avatarIds, ['a01', 'a08', 'a15', 'a22']);
    });
  });

  group('the mode that was sent decides where to go', () {
    testWidgets('Online sent, Shared selected by the time the room exists', (
      tester,
    ) async {
      final cubit = ScriptedCubit()..preHold = Completer<void>();
      final rig = await pumpCreateRoom(tester, cubit: cubit);
      await tapPrimary(tester);
      expect(cubit.created.single['mode'], 'online');

      // Still unlocked: the answer has not come yet.
      await tapSharedMode(tester);
      await tester.pump();
      expect(
        find.byKey(const Key('setup-players')),
        findsNothing,
        reason: 'now Shared',
      );

      cubit.preHold!.complete();
      await tester.pumpAndSettle();

      expect(find.text('waiting'), findsOneWidget);
      expect(find.text('countdown'), findsNothing);
      expect(cubit.startedSessions, isEmpty);
      expect(rig.waitingExtras, [null]);
    });

    testWidgets('Shared sent, Online selected by the time the room exists', (
      tester,
    ) async {
      final cubit = ScriptedCubit()..preHold = Completer<void>();
      await pumpCreateRoom(tester, cubit: cubit);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee']);
      await tapPrimary(tester);
      expect(cubit.created.single['mode'], 'local');

      await tester.tap(rosterBackButton());
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('mode-online')));
      await tester.pump();
      expect(
        find.byKey(const Key('setup-players')),
        findsOneWidget,
        reason: 'now Online',
      );

      cubit.preHold!.complete();
      await tester.pumpAndSettle();

      expect(find.text('countdown'), findsOneWidget);
      expect(find.text('waiting'), findsNothing);
      expect(cubit.startedSessions, ['new-room']);
    });
  });
  group('while the room is created', () {
    testWidgets('everything is locked and the submitted mode decides where '
        'to go', (tester) async {
      final cubit = ScriptedCubit()..hold = Completer<void>();
      await pumpCreateRoom(tester, cubit: cubit);
      await tapPrimary(tester);
      expect(cubit.created, hasLength(1));

      // Mode, tiles and the category card: nothing answers.
      await tester.tap(
        find.byKey(const Key('mode-local')),
        warnIfMissed: false,
      );
      for (final id in ['setup-rounds', 'setup-hint-time', 'setup-players']) {
        await tester.tap(find.byKey(Key(id)), warnIfMissed: false);
        await tester.pump();
      }
      expect(find.byKey(const Key('setup-sheet-ok')), findsNothing);
      expect(theStrip(tester).enabled, isFalse);
      expect(theScene(tester).enabled, isFalse);
      expect(_rounds(tester), '5');
      expect(
        find.byKey(const Key('setup-players')),
        findsOneWidget,
        reason: 'still Online',
      );
      expect(tester.widget<GameButton>(primaryButton()).isLoading, isTrue);
      expect(tester.widget<GameButton>(primaryButton()).onPressed, isNull);

      cubit.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('waiting'), findsOneWidget);
      expect(find.text('countdown'), findsNothing);
      expect(cubit.startedSessions, isEmpty);
    });

    testWidgets('back between the steps is locked too', (tester) async {
      final cubit = ScriptedCubit()..hold = Completer<void>();
      await pumpCreateRoom(tester, cubit: cubit);
      await goToRoster(tester);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee']);
      await tapPrimary(tester);

      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Who is playing?'), findsOneWidget);
      // The header arrow answers, but does nothing while the room is made.
      await tester.tap(rosterBackButton());
      await tester.pump();
      expect(find.text('Who is playing?'), findsOneWidget);
      expect(cubit.created, hasLength(1));

      cubit.hold!.complete();
      await tester.pumpAndSettle();
      expect(find.text('countdown'), findsOneWidget);
      expect(cubit.created.single['mode'], 'local');
    });
  });
}
