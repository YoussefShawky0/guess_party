import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_watcher.dart';

import '../../../../helpers/manual_periodic_clock.dart';

void main() {
  late _Repository repository;
  late ManualPeriodicClock clock;
  late RoomWatcher watcher;
  late List<String> rooms;
  late List<List<Player>> rosters;
  late int roomErrors;

  setUp(() {
    repository = _Repository();
    clock = ManualPeriodicClock();
    rooms = [];
    rosters = [];
    roomErrors = 0;
    watcher = RoomWatcher(
      repository: repository,
      pollInterval: const Duration(seconds: 10),
      isClosed: () => false,
      onRoom: (room) => rooms.add(room.status),
      onPlayers: rosters.add,
      onRoomStreamError: () => roomErrors++,
    );
  });

  tearDown(() async {
    await watcher.cancel();
    await repository.dispose();
  });

  Future<void> pump() => Future<void>.delayed(Duration.zero);

  test('a superseded watch never installs streams', () async {
    final first = watcher.watch('old-room');
    final second = watcher.watch('new-room');
    await Future.wait([first, second]);

    expect(repository.watchedRooms, ['new-room']);
    expect(watcher.activeCount, 2);

    final third = watcher.watch('last-room');
    await watcher.cancel();
    await third;

    expect(repository.watchedRooms, ['new-room']);
    expect(watcher.activeCount, 0);
  });

  test('an event that arrives after cancel is dropped', () async {
    await watcher.watch('room-1');
    repository.emitRoom('waiting');
    await pump();
    expect(rooms, ['waiting']);

    await watcher.cancel();
    repository.emitRoom('active');
    repository.emitPlayers([_player()]);
    await pump();

    expect(rooms, ['waiting']);
    expect(rosters, isEmpty);
  });

  test(
    'trackRoomEvents notices room events and ignores roster events',
    () async {
      await watcher.watch('room-1');
      final arrived = watcher.trackRoomEvents();

      repository.emitPlayers([_player()]);
      await pump();
      expect(arrived(), isFalse);

      repository.emitRoom('waiting');
      await pump();
      expect(arrived(), isTrue);
    },
  );

  test('polling starts on either stream error and needs both streams '
      'healthy to stop', () async {
    await clock.run(() async {
      await watcher.watch('room-1');
      expect(clock.activeTimers, 0);

      repository.emitPlayersError();
      await pump();
      expect(clock.activeTimers, 1);
      expect(roomErrors, 0);

      repository.emitRoomError();
      await pump();
      expect(clock.activeTimers, 1);
      expect(roomErrors, 1);

      repository.emitRoom('waiting');
      await pump();
      expect(clock.activeTimers, 1);

      repository.emitPlayers([_player()]);
      await pump();
      expect(clock.activeTimers, 0);
    });
  });

  test('an older poll answer never replaces a newer one', () async {
    await clock.run(() async {
      final olderRoom = Completer<Room>();
      final newerRoom = Completer<Room>();
      repository.roomAnswers.addAll([olderRoom.future, newerRoom.future]);
      await watcher.watch('room-1');
      repository.emitRoomError();
      await pump();
      clock.tick();
      clock.tick();

      newerRoom.complete(_room('active'));
      await pump();
      olderRoom.complete(_room('waiting'));
      await pump();

      expect(rooms, ['active']);
      expect(rosters, hasLength(1));
    });
  });

  test('a stream event during a poll wins over its answer', () async {
    await clock.run(() async {
      final polledRoom = Completer<Room>();
      final polledRoster = Completer<List<Player>>();
      repository.roomAnswers.add(polledRoom.future);
      repository.rosterAnswers.add(polledRoster.future);
      await watcher.watch('room-1');
      // The roster stream stays down so the poll outlives the room event.
      repository.emitPlayersError();
      repository.emitRoomError();
      await pump();
      clock.tick();

      repository.emitRoom('active');
      await pump();
      polledRoom.complete(_room('waiting'));
      polledRoster.complete([_player()]);
      await pump();

      expect(rooms, ['active']);
      // The roster saw no event of its own, so its poll answer still counts.
      expect(rosters, hasLength(1));
    });
  });
}

class _Repository implements RoomRepository {
  final _roomController = StreamController<Room>.broadcast();
  final _playersController = StreamController<List<Player>>.broadcast();
  final watchedRooms = <String>[];
  final roomAnswers = <Future<Room>>[];
  final rosterAnswers = <Future<List<Player>>>[];

  void emitRoom(String status) => _roomController.add(_room(status));
  void emitPlayers(List<Player> players) => _playersController.add(players);
  void emitRoomError() => _roomController.addError(StateError('room down'));
  void emitPlayersError() =>
      _playersController.addError(StateError('players down'));

  Future<void> dispose() async {
    await _roomController.close();
    await _playersController.close();
  }

  @override
  Stream<Room> watchRoomDetails({required String roomId}) {
    watchedRooms.add(roomId);
    return _roomController.stream;
  }

  @override
  Stream<List<Player>> watchRoomPlayers({required String roomId}) =>
      _playersController.stream;

  @override
  ResultFuture<Room> getRoomDetails({required String roomId}) async => Right(
    roomAnswers.isEmpty ? _room('waiting') : await roomAnswers.removeAt(0),
  );

  @override
  ResultFuture<List<Player>> getRoomPlayers({required String roomId}) async =>
      Right(rosterAnswers.isEmpty ? const [] : await rosterAnswers.removeAt(0));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Room _room(String status) => Room(
  id: 'room-1',
  hostId: 'host-1',
  category: 'movies',
  maxRounds: 5,
  currentRound: 0,
  roomCode: '123456',
  status: status,
  usedCharacterIds: const [],
  maxPlayers: 6,
  roundDuration: 60,
  gameMode: 'online',
);

Player _player() => const Player(
  id: 'player-1',
  roomId: 'room-1',
  userId: 'user-1',
  username: 'User',
  score: 0,
  isHost: false,
);
