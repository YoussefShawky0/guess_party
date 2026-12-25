import 'dart:async';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';

import '../../../helpers/manual_periodic_clock.dart';
import '../presentation/cubit/room_cubit_test.dart'
    show FakeRoomRepository, roomWithStatus;

void main() {
  const count = int.fromEnvironment('ROOM_MODEL_CASES', defaultValue: 120);
  const first = int.fromEnvironment('ROOM_MODEL_SEED', defaultValue: 0);
  const tick = Duration(seconds: 1);

  test('room read and realtime delivery converge', () async {
    final clock = ManualPeriodicClock();
    await clock.run(() async {
      for (var seed = first; seed < first + count; seed++) {
        final random = Random(seed);
        final server = FakeRoomRepository();
        final cubit = RoomCubit(repository: server, pollFallbackInterval: tick);
        final emitted = <String>[];
        final subscription = cubit.stream.listen((state) {
          if (state is RoomDetailsLoaded) emitted.add(state.room.status);
        });
        final trace = <String>[];
        final reads = <Completer<Room>>[];
        try {
          await cubit.watchRoomStatus(roomId: 'room-1');
          await Future<void>.delayed(Duration.zero);
          server.emitRoomError();
          trace.add('stream lost');
          await Future<void>.delayed(Duration.zero);

          // The room ledger walks waiting -> active -> finished once. Each
          // fetch captures its own server value and returns on a separate turn.
          final statuses = ['waiting', 'active', 'finished'];
          final deliveries = <Future<void> Function()>[];
          for (final status in statuses) {
            final room = roomWithStatus(status);
            server.currentRoom = room;
            trace.add('server $status');
            final receipt = Completer<Room>();
            reads.add(receipt);
            server.detailsAnswers.add(receipt.future);
            clock.tick();
            await Future<void>.delayed(Duration.zero);
            deliveries.add(() async {
              trace.add('complete poll $status');
              receipt.complete(room);
              await Future<void>.delayed(Duration.zero);
            });
            for (var i = 0; i < random.nextInt(3); i++) {
              deliveries.add(() async {
                trace.add('realtime $status');
                server.emitRoom(room);
                await Future<void>.delayed(Duration.zero);
              });
            }
          }

          deliveries.shuffle(random);
          for (final deliver in deliveries) {
            await deliver();
          }
          server.emitRoom(roomWithStatus('finished'));
          trace.add('realtime recovery finished');
          await Future<void>.delayed(Duration.zero);
          expect((cubit.state as RoomDetailsLoaded).room.status, 'finished');
          expect(emitted.map(statuses.indexOf), isNonDecreasing);
          expect(cubit.activeSessionSubscriptionCount, 2);

          server.emitRoomError();
          await Future<void>.delayed(Duration.zero);
          final late = Completer<Room>();
          reads.add(late);
          server.detailsAnswers.add(late.future);
          clock.tick();
          await Future<void>.delayed(Duration.zero);
          trace.add('close while poll in flight');
          await cubit.close();
          final before = emitted.length;
          late.complete(roomWithStatus('waiting'));
          clock.tick();
          await Future<void>.delayed(Duration.zero);
          expect(emitted.length, before);
          expect(cubit.activeSessionSubscriptionCount, 0);
          expect(clock.activeTimers, 0);
          final calls = server.detailsCalls;
          clock.tick();
          await Future<void>.delayed(Duration.zero);
          expect(server.detailsCalls, calls);
        } catch (error, stack) {
          Error.throwWithStackTrace(
            StateError('seed=$seed\n${trace.join('\n')}\n$error'),
            stack,
          );
        } finally {
          await cubit.close();
          for (final read in reads) {
            if (!read.isCompleted) read.complete(roomWithStatus('finished'));
          }
          await subscription.cancel();
          await server.dispose();
        }
      }
    });
  });
}

final isNonDecreasing = predicate<Iterable<int>>((values) {
  var last = -1;
  for (final value in values) {
    if (value < last) return false;
    last = value;
  }
  return true;
}, 'contains no backward room transition');
