import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/cups/domain/entities/room_cup.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';

import '../../../helpers/recording_analytics.dart';
import '../cups_test_data.dart';

void main() {
  group('RoomCupCubit', () {
    late FakeCupsRepository repository;
    late RecordingAnalytics analytics;
    late RoomCupCubit cubit;
    final withCup = sampleRoomCup();
    final fewer = sampleRoomCup(membersInRoom: 2);

    setUp(() {
      repository = FakeCupsRepository();
      analytics = RecordingAnalytics();
      cubit = RoomCupCubit(
        repository: repository,
        roomId: 'room-1',
        analytics: analytics,
      );
      addTearDown(cubit.close);
    });

    test('load reads the cup of the room', () async {
      final load = cubit.load();
      repository.getRoom.pending.single.complete(Right(withCup));
      await load;

      expect(cubit.state.roomCup, withCup);
      expect(repository.log, ['getRoom:room-1']);
    });

    test('a failed load is silent and keeps what is known', () async {
      var load = cubit.load();
      repository.getRoom.pending.last.complete(Right(withCup));
      await load;

      load = cubit.load();
      repository.getRoom.pending.last.complete(failed(AppErrorCode.network));
      await load;

      expect(cubit.state.roomCup, withCup);
    });

    test('a failed first load leaves nothing to show', () async {
      final load = cubit.load();
      repository.getRoom.pending.last.complete(failed(AppErrorCode.network));
      await load;
      expect(cubit.state.roomCup, isNull);
    });

    test('a reload with a different count replaces the data', () async {
      var load = cubit.load();
      repository.getRoom.pending.last.complete(Right(withCup));
      await load;
      load = cubit.load();
      repository.getRoom.pending.last.complete(Right(fewer));
      await load;
      expect(cubit.state.roomCup?.membersInRoom, 2);
    });

    test('an older read never replaces a newer one', () async {
      final slow = cubit.load();
      final fast = cubit.load();
      repository.getRoom.pending[1].complete(Right(fewer));
      await fast;
      repository.getRoom.pending[0].complete(Right(withCup));
      await slow;
      expect(cubit.state.roomCup, fewer);
    });

    test('choices are the running cups, kept while they refresh', () async {
      var load = cubit.loadChoices();
      expect(cubit.state.isLoadingChoices, isTrue);
      repository.myCups.pending.last.complete(
        Right(
          sampleMyCups(
            running: [cupSummaryJson()],
            finished: [
              cupSummaryJson(overrides: {'id': 'old'}),
            ],
          ),
        ),
      );
      await load;
      expect(cubit.state.choices?.map((c) => c.id), ['cup-1']);
      expect(cubit.state.isLoadingChoices, isFalse);

      load = cubit.loadChoices();
      expect(cubit.state.choices, isNotNull);
      repository.myCups.pending.last.complete(failed(AppErrorCode.network));
      await load;
      expect(cubit.state.choices?.map((c) => c.id), ['cup-1']);
      expect(cubit.state.choicesError, AppErrorCode.network);

      load = cubit.loadChoices();
      repository.myCups.pending.last.complete(Right(sampleMyCups(running: [])));
      await load;
      expect(cubit.state.choices, isEmpty);
      expect(cubit.state.choicesError, isNull);
    });

    test('a failed first choices load leaves only the code', () async {
      final load = cubit.loadChoices();
      repository.myCups.pending.last.complete(failed(AppErrorCode.network));
      await load;
      expect(cubit.state.choices, isNull);
      expect(cubit.state.choicesError, AppErrorCode.network);
    });

    test('choosing saves the cup, takes the answer and tracks once', () async {
      final choose = cubit.choose('cup-1');
      expect(cubit.state.isSaving, isTrue);
      repository.setRoom.pending.single.complete(Right(withCup));

      expect(await choose, isNull);
      expect(cubit.state.roomCup, withCup);
      expect(cubit.state.isSaving, isFalse);
      expect(analytics.names, ['cup_room_chosen']);
      expect(analytics.events.single.params, isEmpty);
      expect(repository.log, ['setRoom:room-1:cup-1']);
    });

    test('clearing sends null and is not tracked as a choice', () async {
      repository.setRoom.answer = Right(noRoomCup());
      expect(await cubit.choose(null), isNull);
      expect(cubit.state.roomCup?.cup, isNull);
      expect(analytics.events, isEmpty);
      expect(repository.log, ['setRoom:room-1:null']);
    });

    test('a failed choice returns the code and keeps the old cup', () async {
      repository.getRoom.answer = Right(withCup);
      await cubit.load();
      repository.setRoom.answer = failed(AppErrorCode.cupRoomLocked);

      expect(await cubit.choose('cup-2'), AppErrorCode.cupRoomLocked);
      expect(cubit.state.roomCup, withCup);
      expect(cubit.state.isSaving, isFalse);
      expect(analytics.events, isEmpty);
    });

    test(
      'a second tap while saving is a duplicate, not a second call',
      () async {
        final choose = cubit.choose('cup-1');
        expect(await cubit.choose('cup-2'), AppErrorCode.duplicateAction);
        repository.setRoom.pending.single.complete(Right(withCup));
        await choose;
        expect(repository.log, ['setRoom:room-1:cup-1']);
      },
    );

    test('a read that started before a choice cannot undo it', () async {
      final load = cubit.load();
      final choose = cubit.choose('cup-1');
      repository.setRoom.pending.single.complete(Right(withCup));
      await choose;
      repository.getRoom.pending.single.complete(Right(noRoomCup()));
      await load;
      expect(cubit.state.roomCup, withCup);
    });

    test('closed while saving: no emit, no tracking', () async {
      final choose = cubit.choose('cup-1');
      await cubit.close();
      repository.setRoom.pending.single.complete(Right(withCup));
      expect(await choose, isNull);
      expect(analytics.events, isEmpty);
    });

    test('closed while loading: the answer is dropped', () async {
      final load = cubit.load();
      final choices = cubit.loadChoices();
      await cubit.close();
      repository.getRoom.pending.single.complete(Right(withCup));
      repository.myCups.pending.single.complete(Right(sampleMyCups()));
      await load;
      await choices;
      expect(cubit.state.roomCup, isNull);
      expect(cubit.state.choices, isNull);
    });

    test('everything on a closed cubit does nothing', () async {
      await cubit.close();
      await cubit.load();
      await cubit.loadChoices();
      expect(await cubit.choose('c'), AppErrorCode.duplicateAction);
      await cubit.keep('c');
      expect(repository.log, isEmpty);
    });

    test('keep sets the cup of the old room once', () async {
      repository.setRoom.answer = Right(withCup);
      await cubit.keep('cup-1');
      expect(cubit.state.roomCup, withCup);
      expect(repository.log, ['setRoom:room-1:cup-1']);
      expect(analytics.events, isEmpty);
    });

    test('keep that fails reads the room instead, silently', () async {
      repository.setRoom.answer = failed(AppErrorCode.cupNotFound);
      repository.getRoom.answer = Right(noRoomCup());

      await cubit.keep('cup-1');

      expect(repository.log, ['setRoom:room-1:cup-1', 'getRoom:room-1']);
      expect(cubit.state.roomCup?.cup, isNull);
      expect(cubit.state.isSaving, isFalse);
    });

    test('keep that fails twice shows nothing and does not throw', () async {
      repository.setRoom.answer = failed(AppErrorCode.network);
      repository.getRoom.answer = failed(AppErrorCode.network);
      await cubit.keep('cup-1');
      expect(cubit.state.roomCup, isNull);
    });
  });

  group('GameOverCupCubit', () {
    late FakeCupsRepository repository;
    final counted = sampleRoomCup(result: resultJson());
    final notCounted = sampleRoomCup(result: resultJson(counted: false));
    final unfinished = sampleRoomCup();

    // A cubit the test closes itself must not be closed again by a tear-down:
    // on the fake clock a second close never completes.
    GameOverCupCubit build({bool closedByTest = false}) {
      final cubit = GameOverCupCubit(repository: repository, roomId: 'room-1');
      if (!closedByTest) addTearDown(cubit.close);
      return cubit;
    }

    // The cubit waits with a Timer: widget tests run on a fake clock, and fail
    // when a timer is still pending at the end.
    Future<GameOverCupCubit> started(
      WidgetTester tester, {
      bool closedByTest = false,
    }) async {
      final cubit = build(closedByTest: closedByTest);
      unawaited(cubit.load());
      await tester.pump();
      return cubit;
    }

    setUp(() => repository = FakeCupsRepository());

    test('the default delays are 1, 2 and 4 seconds', () {
      expect(GameOverCupCubit.defaultRetryDelays, const [
        Duration(seconds: 1),
        Duration(seconds: 2),
        Duration(seconds: 4),
      ]);
    });

    testWidgets('a counted game is read once and not asked again', (
      tester,
    ) async {
      repository.getRoom.answer = Right(counted);
      final cubit = await started(tester);
      await tester.pump(const Duration(seconds: 30));

      expect(cubit.state.roomCup, counted);
      expect(repository.log, ['getRoom:room-1']);
    });

    testWidgets('a game that did not count is also final', (tester) async {
      repository.getRoom.answer = Right(notCounted);
      final cubit = await started(tester);
      await tester.pump(const Duration(seconds: 30));

      expect(cubit.state.roomCup?.result?.counted, isFalse);
      expect(repository.log, hasLength(1));
    });

    testWidgets('a room without a cup is read once', (tester) async {
      repository.getRoom.answer = Right(noRoomCup());
      final cubit = await started(tester);
      await tester.pump(const Duration(seconds: 30));

      expect(cubit.state.roomCup?.cup, isNull);
      expect(repository.log, hasLength(1));
    });

    testWidgets('no result yet: asks again after 1, 2 and 4 seconds', (
      tester,
    ) async {
      final cubit = await started(tester);
      Future<void> answer(RoomCup roomCup) async {
        repository.getRoom.pending.last.complete(Right(roomCup));
        await tester.pump();
      }

      await answer(unfinished);
      expect(repository.log, hasLength(1));
      expect(cubit.state.roomCup?.result, isNull);

      await tester.pump(const Duration(milliseconds: 999));
      expect(repository.log, hasLength(1));
      await tester.pump(const Duration(milliseconds: 1));
      expect(repository.log, hasLength(2));
      await answer(unfinished);

      await tester.pump(const Duration(milliseconds: 1999));
      expect(repository.log, hasLength(2));
      await tester.pump(const Duration(milliseconds: 1));
      expect(repository.log, hasLength(3));
      await answer(unfinished);

      await tester.pump(const Duration(milliseconds: 3999));
      expect(repository.log, hasLength(3));
      await tester.pump(const Duration(milliseconds: 1));
      expect(repository.log, hasLength(4));
      await answer(counted);

      expect(cubit.state.roomCup, counted);
      await tester.pump(const Duration(seconds: 30));
      expect(repository.log, hasLength(4));
    });

    testWidgets('the result shows up as soon as it exists', (tester) async {
      final cubit = await started(tester);
      repository.getRoom.pending.last.complete(Right(unfinished));
      await tester.pump(const Duration(seconds: 1));
      repository.getRoom.pending.last.complete(Right(counted));
      await tester.pump();

      expect(cubit.state.roomCup, counted);
      await tester.pump(const Duration(seconds: 30));
      expect(repository.log, hasLength(2));
    });

    testWidgets('still no result after the last wait: gives up, silently', (
      tester,
    ) async {
      repository.getRoom.answer = Right(unfinished);
      final cubit = await started(tester);
      await tester.pump(const Duration(seconds: 60));

      // The first read plus one per delay.
      expect(repository.log, hasLength(4));
      expect(cubit.state.roomCup, unfinished);
    });

    testWidgets('a failed read ends silently, with no retry and no state', (
      tester,
    ) async {
      repository.getRoom.answer = failed(AppErrorCode.network);
      final cubit = await started(tester);
      await tester.pump(const Duration(seconds: 60));

      expect(repository.log, hasLength(1));
      expect(cubit.state.roomCup, isNull);
    });

    testWidgets('a failure after a retry keeps what was shown and stops', (
      tester,
    ) async {
      repository.getRoom.answer = Right(unfinished);
      final cubit = await started(tester);
      repository.getRoom.answer = failed(AppErrorCode.network);
      await tester.pump(const Duration(seconds: 60));

      expect(repository.log, hasLength(2));
      expect(cubit.state.roomCup, unfinished);
    });

    testWidgets('closing cancels the pending wait: no timer, no more calls', (
      tester,
    ) async {
      repository.getRoom.answer = Right(unfinished);
      final cubit = await started(tester, closedByTest: true);
      expect(repository.log, hasLength(1));

      unawaited(cubit.close());
      await tester.pump();
      await tester.pump(const Duration(seconds: 60));

      expect(repository.log, hasLength(1));
      // A timer left behind would fail the test here.
    });

    testWidgets('closed during a call: the answer is dropped', (tester) async {
      final cubit = await started(tester, closedByTest: true);
      unawaited(cubit.close());
      repository.getRoom.pending.single.complete(Right(unfinished));
      await tester.pump(const Duration(seconds: 60));

      expect(repository.log, hasLength(1));
      expect(cubit.state.roomCup, isNull);
    });

    testWidgets('load runs once however often it is called', (tester) async {
      repository.getRoom.answer = Right(counted);
      final cubit = build();
      unawaited(cubit.load());
      unawaited(cubit.load());
      await tester.pump();
      unawaited(cubit.load());
      await tester.pump();
      expect(repository.log, hasLength(1));
    });

    test('load on a closed cubit does nothing', () async {
      final cubit = build();
      await cubit.close();
      await cubit.load();
      expect(repository.log, isEmpty);
    });
  });
}
