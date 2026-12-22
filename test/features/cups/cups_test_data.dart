import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/cups/data/models/cup_detail_model.dart';
import 'package:guess_party/features/cups/data/models/my_cups_model.dart';
import 'package:guess_party/features/cups/data/models/room_cup_model.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/domain/entities/room_cup.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';

/// A cup in `get_my_cups`.
Map<String, Object?> cupSummaryJson({
  Map<String, Object?> overrides = const {},
}) => {
  'id': 'cup-1',
  'name': 'Friday',
  'ends_in_seconds': 90000,
  'members': 6,
  'games': 3,
  'place': 2,
  'champion': false,
  ...overrides,
};

Map<String, Object?> myCupsJson({
  List<Map<String, Object?>>? running,
  List<Map<String, Object?>>? finished,
}) => {
  'running': running ?? [cupSummaryJson()],
  'finished': finished ?? <Map<String, Object?>>[],
};

/// A member in `get_cup`.
Map<String, Object?> memberJson(
  String id, {
  Object? name = 'Omar',
  Object? avatar = 'a03',
  bool isMe = false,
  bool active = true,
  Object? played = 3,
  Object? points = 7,
  Object? place = 1,
  bool champion = false,
}) => {
  'id': id,
  'display_name': name,
  'avatar_id': avatar,
  'is_me': isMe,
  'active': active,
  'played': played,
  'points': points,
  'place': place,
  'champion': champion,
};

Map<String, Object?> cupJson({
  Map<String, Object?> overrides = const {},
  List<Map<String, Object?>>? members,
}) => {
  'id': 'cup-1',
  'name': 'Friday',
  'code': 'ABCD2345',
  'ends_in_seconds': 90000,
  'games': 3,
  'members': members ?? [memberJson('m1')],
  ...overrides,
};

/// Three people, one of them me, one who left, one deleted account.
Map<String, Object?> standingsJson({
  Map<String, Object?> overrides = const {},
}) => cupJson(
  overrides: overrides,
  members: [
    memberJson('m1', name: 'Omar', points: 7, place: 1),
    memberJson(
      'm2',
      name: 'Layla',
      avatar: null,
      isMe: true,
      played: 2,
      points: 5,
      place: 2,
    ),
    memberJson(
      'm3',
      name: 'Sam',
      active: false,
      played: 1,
      points: 1,
      place: 3,
    ),
    memberJson(
      'm4',
      name: null,
      avatar: null,
      played: 0,
      points: 0,
      place: null,
    ),
  ],
);

Map<String, Object?> resultJson({
  bool counted = true,
  Object? points = 3,
  Object? gamePlace = 1,
  Object? total = 7,
  Object? place = 2,
}) => counted
    ? {
        'counted': true,
        'points': points,
        'game_place': gamePlace,
        'total': total,
        'place': place,
      }
    : {'counted': false};

/// `get_room_cup` for a room with the cup "Friday".
Map<String, Object?> roomCupJson({
  bool isMember = true,
  Object? membersInRoom = 4,
  Object? result,
}) => {
  'cup': {'id': 'cup-1', 'name': 'Friday'},
  'is_member': isMember,
  'members_in_room': membersInRoom,
  'result': result,
};

MyCups sampleMyCups({
  List<Map<String, Object?>>? running,
  List<Map<String, Object?>>? finished,
}) => MyCupsModel.fromJson(myCupsJson(running: running, finished: finished));

CupDetail sampleCup({Map<String, Object?> overrides = const {}}) =>
    CupDetailModel.fromJson(standingsJson(overrides: overrides));

RoomCup sampleRoomCup({
  bool isMember = true,
  int membersInRoom = 4,
  Object? result,
}) => RoomCupModel.fromJson(
  roomCupJson(isMember: isMember, membersInRoom: membersInRoom, result: result),
);

/// A room whose cup is [id] / [name].
RoomCup roomCupFor(
  String id,
  String name, {
  int membersInRoom = 4,
  bool isMember = true,
  Object? result,
}) => RoomCupModel.fromJson({
  'cup': {'id': id, 'name': name},
  'is_member': isMember,
  'members_in_room': membersInRoom,
  'result': result,
});

RoomCup noRoomCup() => RoomCupModel.fromJson({'cup': null});

Either<Failure, T> failed<T>(AppErrorCode code) =>
    Left(ServerFailure('test failure', code: code));

/// One method of the fake: answers at once when [answer] is set, otherwise
/// waits on a completer the test finishes by hand.
class Reply<T> {
  Either<Failure, T>? answer;
  final List<Completer<Either<Failure, T>>> pending = [];
  int calls = 0;

  Future<Either<Failure, T>> next() {
    calls++;
    final immediate = answer;
    if (immediate != null) return Future.value(immediate);
    final completer = Completer<Either<Failure, T>>();
    pending.add(completer);
    return completer.future;
  }
}

/// Everything the cups cubits ask for, with a log of the arguments.
class FakeCupsRepository implements CupsRepository {
  final log = <String>[];

  final create = Reply<String>();
  final join = Reply<String>();
  final leave = Reply<void>();
  final myCups = Reply<MyCups>();
  final cup = Reply<CupDetail>();
  final setRoom = Reply<RoomCup>();
  final getRoom = Reply<RoomCup>();

  @override
  ResultFuture<String> createCup(String name) {
    log.add('create:$name');
    return create.next();
  }

  @override
  ResultFuture<String> joinCup(String code) {
    log.add('join:$code');
    return join.next();
  }

  @override
  ResultVoid leaveCup(String cupId) {
    log.add('leave:$cupId');
    return leave.next();
  }

  @override
  ResultFuture<MyCups> getMyCups() {
    log.add('myCups');
    return myCups.next();
  }

  @override
  ResultFuture<CupDetail> getCup(String cupId) {
    log.add('cup:$cupId');
    return cup.next();
  }

  @override
  ResultFuture<RoomCup> setRoomCup({required String roomId, String? cupId}) {
    log.add('setRoom:$roomId:$cupId');
    return setRoom.next();
  }

  @override
  ResultFuture<RoomCup> getRoomCup(String roomId) {
    log.add('getRoom:$roomId');
    return getRoom.next();
  }
}
