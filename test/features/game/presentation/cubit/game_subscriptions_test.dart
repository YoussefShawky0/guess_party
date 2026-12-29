import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_subscriptions.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';

void main() {
  late _Streams repository;
  late GameSubscriptions subscriptions;
  late List<String> delivered;

  setUp(() {
    repository = _Streams();
    subscriptions = GameSubscriptions(
      repository,
      GameTracker(const NoopAnalyticsService()),
    );
    delivered = [];
  });

  Future<void> replace(String id) => subscriptions.replace(
    id,
    roomId: id,
    isSessionCurrent: () => true,
    onRound: (round) => delivered.add(round.id),
    onPlayers: (_) => delivered.add('players'),
    onRoomStatus: delivered.add,
  );

  test('only the latest replacement installs streams', () async {
    await replace('old');
    final superseded = replace('superseded');
    expect(subscriptions.activeCount, 0);

    await replace('latest');
    repository.status['latest']!.add('latest event');
    await Future<void>.delayed(Duration.zero);

    repository.oldRoundCancelled.complete();
    await superseded;

    expect(repository.roundIds, ['old', 'latest']);
    expect(delivered, ['latest event']);
    expect(subscriptions.activeCount, 3);
    await subscriptions.cancel();
  });

  test('cancel rejects late events and cancels in order', () async {
    await replace('old');
    final closing = subscriptions.cancel();
    expect(repository.cancellations, ['round']);

    repository.players['old']!.add(const []);
    repository.status['old']!.add('late event');
    await Future<void>.delayed(Duration.zero);
    expect(delivered, isEmpty);
    expect(repository.cancellations, ['round']);

    repository.oldRoundCancelled.complete();
    await closing;

    expect(repository.cancellations, ['round', 'players', 'status']);
    expect(subscriptions.activeCount, 0);
  });

  test('cancel supersedes a replacement still cancelling', () async {
    await replace('old');
    final replacing = replace('pending');
    await subscriptions.cancel();

    repository.oldRoundCancelled.complete();
    await replacing;

    expect(repository.roundIds, ['old']);
    expect(subscriptions.activeCount, 0);
  });

  test(
    'a room stream that closes without an error requests recovery',
    () async {
      final recovered = <bool>[];
      final connectionChanges = <bool>[];
      try {
        await subscriptions.replace(
          'round',
          roomId: 'room',
          isSessionCurrent: () => true,
          onRound: (_) {},
          onPlayers: (_) {},
          onRoomStatus: (_) {},
          onConnectionChanged: connectionChanges.add,
          onRecover: (resubscribe) async => recovered.add(resubscribe),
        );
        await repository.status['room']!.close();
        expect(connectionChanges, [true]);
        expect(recovered, [true]);
      } finally {
        await subscriptions.cancel();
      }
    },
  );

  test(
    'fallback reads are spaced out and stop on events or background',
    () async {
      final timers = <_PollTimer>[];
      await runZoned(
        () async {
          final reads = <bool>[];
          await subscriptions.replace(
            'round',
            roomId: 'room',
            isSessionCurrent: () => true,
            onRound: (_) {},
            onPlayers: (_) {},
            onRoomStatus: (_) {},
            onRecover: (resubscribe) async => reads.add(resubscribe),
          );
          try {
            expect(timers, isEmpty);
            final status = repository.status['room']!;
            status.addError(StateError('stream unavailable'));
            await Future<void>.delayed(Duration.zero);
            expect(reads, [true]);
            expect(timers.single.delay, const Duration(seconds: 15));

            timers.single.fire();
            await Future<void>.delayed(Duration.zero);
            expect(reads, [true, false]);
            expect(timers.last.delay, const Duration(seconds: 15));

            subscriptions.setForeground(false);
            expect(timers.last.isActive, isFalse);
            timers.last.fire();
            expect(reads, [true, false]);
            subscriptions.setForeground(true);
            expect(timers.last.delay, const Duration(seconds: 15));
            timers.last.fire();
            await Future<void>.delayed(Duration.zero);
            expect(reads, [true, false, false]);

            status.add('active');
            await Future<void>.delayed(Duration.zero);
            expect(subscriptions.isRecovering, isFalse);
            timers.last.fire();
            expect(reads, [true, false, false]);
          } finally {
            await subscriptions.cancel();
          }
        },
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, callback) {
            if (duration == Duration.zero) {
              return parent.createTimer(zone, duration, callback);
            }
            final timer = _PollTimer(duration, zone.bindCallback(callback));
            timers.add(timer);
            return timer;
          },
        ),
      );
    },
  );
}

class _PollTimer implements Timer {
  _PollTimer(this.delay, this.callback);

  final Duration delay;
  final void Function() callback;

  @override
  bool isActive = true;

  @override
  int tick = 0;

  @override
  void cancel() => isActive = false;

  void fire() {
    if (!isActive) return;
    isActive = false;
    tick++;
    callback();
  }
}

class _Streams implements GameRepository {
  final oldRoundCancelled = Completer<void>();
  final roundIds = <String>[];
  final cancellations = <String>[];
  final players = <String, StreamController<List<Player>>>{};
  final status = <String, StreamController<String>>{};

  @override
  Stream<RoundInfo> watchRoundUpdates({required String roundId}) {
    roundIds.add(roundId);
    return StreamController<RoundInfo>(
      onCancel: () {
        cancellations.add('round');
        return roundId == 'old' ? oldRoundCancelled.future : null;
      },
    ).stream;
  }

  @override
  Stream<List<Player>> watchRoomPlayers({required String roomId}) {
    final controller = StreamController<List<Player>>(
      onCancel: () => cancellations.add('players'),
    );
    players[roomId] = controller;
    return controller.stream;
  }

  @override
  Stream<String> watchRoomStatus({required String roomId}) {
    final controller = StreamController<String>(
      onCancel: () => cancellations.add('status'),
    );
    status[roomId] = controller;
    return controller.stream;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
