import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/cups/data/datasources/cups_remote_data_source.dart';
import 'package:guess_party/features/cups/data/models/cup_detail_model.dart';
import 'package:guess_party/features/cups/data/models/my_cups_model.dart';
import 'package:guess_party/features/cups/data/models/room_cup_model.dart';
import 'package:guess_party/features/cups/data/repositories/cups_repository_impl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../cups_test_data.dart';

class _Remote implements CupsRemoteDataSource {
  Object? error;
  final log = <String>[];

  void _fail() {
    if (error case final Object error) throw error;
  }

  @override
  Future<String> createCup(String name) async {
    log.add('create:$name');
    _fail();
    return 'new-cup';
  }

  @override
  Future<String> joinCup(String code) async {
    log.add('join:$code');
    _fail();
    return 'joined-cup';
  }

  @override
  Future<void> leaveCup(String cupId) async {
    log.add('leave:$cupId');
    _fail();
  }

  @override
  Future<MyCupsModel> getMyCups() async {
    log.add('myCups');
    _fail();
    return MyCupsModel.fromJson(myCupsJson());
  }

  @override
  Future<CupDetailModel> getCup(String cupId) async {
    log.add('cup:$cupId');
    _fail();
    return CupDetailModel.fromJson(standingsJson());
  }

  @override
  Future<RoomCupModel> setRoomCup({
    required String roomId,
    String? cupId,
  }) async {
    log.add('setRoom:$roomId:$cupId');
    _fail();
    return RoomCupModel.fromJson(roomCupJson());
  }

  @override
  Future<RoomCupModel> getRoomCup(String roomId) async {
    log.add('getRoom:$roomId');
    _fail();
    return RoomCupModel.fromJson(roomCupJson());
  }
}

PostgrestException _db(String message, {String code = 'P0001'}) =>
    PostgrestException(message: message, code: code);

void main() {
  late _Remote remote;
  late CupsRepositoryImpl repository;

  setUp(() {
    remote = _Remote();
    repository = CupsRepositoryImpl(remoteDataSource: remote);
  });

  test('every call goes to the data source with its arguments', () async {
    expect(
      (await repository.createCup('Friday')).getOrElse(() => ''),
      'new-cup',
    );
    expect(
      (await repository.joinCup('abcd-2345')).getOrElse(() => ''),
      'joined-cup',
    );
    expect((await repository.leaveCup('c1')).isRight(), isTrue);
    expect((await repository.getMyCups()).isRight(), isTrue);
    expect((await repository.getCup('c2')).isRight(), isTrue);
    expect(
      (await repository.setRoomCup(roomId: 'r1', cupId: 'c3')).isRight(),
      isTrue,
    );
    expect((await repository.setRoomCup(roomId: 'r1')).isRight(), isTrue);
    expect((await repository.getRoomCup('r2')).isRight(), isTrue);

    expect(remote.log, [
      'create:Friday',
      'join:abcd-2345',
      'leave:c1',
      'myCups',
      'cup:c2',
      'setRoom:r1:c3',
      'setRoom:r1:null',
      'getRoom:r2',
    ]);
  });

  final errors = <String, (Object, AppErrorCode)>{
    'AUTH_REQUIRED': (
      _db('AUTH_REQUIRED', code: '28000'),
      AppErrorCode.authRequired,
    ),
    'INVALID_CUP_NAME': (_db('INVALID_CUP_NAME'), AppErrorCode.invalidCupName),
    'CUP_LIMIT_REACHED': (
      _db('CUP_LIMIT_REACHED'),
      AppErrorCode.cupLimitReached,
    ),
    'CUP_FULL': (_db('CUP_FULL'), AppErrorCode.cupFull),
    'CUP_NOT_FOUND': (_db('CUP_NOT_FOUND'), AppErrorCode.cupNotFound),
    'CUP_ROOM_LOCKED': (_db('CUP_ROOM_LOCKED'), AppErrorCode.cupRoomLocked),
    'wrapped CUP_FULL': (
      Exception('join failed: CUP_FULL'),
      AppErrorCode.cupFull,
    ),
    'timeout': (TimeoutException('slow'), AppErrorCode.network),
    'malformed data': (const FormatException('bad'), AppErrorCode.unknown),
  };

  for (final entry in errors.entries) {
    test('maps ${entry.key} to a stable failure code on every call', () async {
      remote.error = entry.value.$1;
      final expected = entry.value.$2;

      final results = [
        await repository.createCup('x'),
        await repository.joinCup('x'),
        await repository.leaveCup('x'),
        await repository.getMyCups(),
        await repository.getCup('x'),
        await repository.setRoomCup(roomId: 'r', cupId: 'c'),
        await repository.getRoomCup('r'),
      ];
      for (final result in results) {
        expect(result.fold((f) => f.code, (_) => null), expected);
      }
    });
  }

  test('a failure never carries raw server text to a player', () async {
    remote.error = _db('CUP_FULL secret detail');
    final failure = (await repository.joinCup('x')).fold((f) => f, (_) => null);
    expect(failure!.code, AppErrorCode.cupFull);
  });
}
