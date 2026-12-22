import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/friends/data/datasources/friends_remote_data_source.dart';
import 'package:guess_party/features/friends/data/repositories/friends_repository_impl.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _Remote extends Fake implements FriendsRemoteDataSource {
  Object? error;
  String? requestedCode;
  String? watchedUser;
  final signals = StreamController<void>();

  @override
  Future<FriendRequestOutcome> sendRequestByCode(String code) async {
    requestedCode = code;
    if (error case final Object error) throw error;
    return FriendRequestOutcome.sent;
  }

  @override
  Future<void> declineRoomInvite(String inviteId) async {
    if (error case final Object error) throw error;
  }

  @override
  Stream<void> watchMyRoomInviteChanges({required String userId}) {
    watchedUser = userId;
    return signals.stream;
  }
}

void main() {
  const codes = {
    'FRIEND_CODE_NOT_FOUND': AppErrorCode.friendCodeNotFound,
    'CANNOT_ADD_SELF': AppErrorCode.cannotAddSelf,
    'FRIEND_LIMIT_REACHED': AppErrorCode.friendLimitReached,
    'FRIEND_REQUEST_NOT_FOUND': AppErrorCode.friendRequestNotFound,
    'NOT_FRIENDS': AppErrorCode.notFriends,
    'UNBLOCK_FIRST': AppErrorCode.unblockFirst,
    'INVITE_EXPIRED': AppErrorCode.inviteExpired,
    'AUTH_REQUIRED': AppErrorCode.authRequired,
    'INVITE_NOT_FOUND': AppErrorCode.inviteNotFound,
    'PLAYER_NOT_FOUND': AppErrorCode.playerNotFound,
    'ROOM_NOT_FOUND': AppErrorCode.roomNotFound,
    'ROOM_MEMBER_REQUIRED': AppErrorCode.roomMemberRequired,
    'ONLINE_ROOM_REQUIRED': AppErrorCode.onlineRoomRequired,
    'ROOM_ALREADY_STARTED': AppErrorCode.roomAlreadyStarted,
    'ROOM_FULL': AppErrorCode.roomFull,
  };

  for (final entry in codes.entries) {
    test('maps ${entry.key} to a stable failure code', () async {
      final remote = _Remote()..error = PostgrestException(message: entry.key);
      final repository = FriendsRepositoryImpl(remoteDataSource: remote);
      final result = await repository.sendRequestByCode('test-code');
      expect(result.fold((failure) => failure.code, (_) => null), entry.value);
    });
  }

  test('maps network and unknown errors on void RPCs', () async {
    final remote = _Remote();
    final repository = FriendsRepositoryImpl(remoteDataSource: remote);
    remote.error = TimeoutException('request timed out');
    final network = await repository.declineRoomInvite('invite');
    expect(
      network.fold((failure) => failure.code, (_) => null),
      AppErrorCode.network,
    );
    remote.error = const FormatException('invalid response');
    final unknown = await repository.declineRoomInvite('invite');
    expect(
      unknown.fold((failure) => failure.code, (_) => null),
      AppErrorCode.unknown,
    );
  });

  test(
    'passes the typed code through and preserves a successful result',
    () async {
      final remote = _Remote();
      final repository = FriendsRepositoryImpl(remoteDataSource: remote);
      final result = await repository.sendRequestByCode('ab-cd 2345');
      expect(remote.requestedCode, 'ab-cd 2345');
      expect(
        result.fold((_) => null, (outcome) => outcome),
        FriendRequestOutcome.sent,
      );
      expect((await repository.declineRoomInvite('invite')).isRight(), isTrue);
    },
  );

  test('forwards signals and recoverable stream errors', () async {
    final remote = _Remote();
    final repository = FriendsRepositoryImpl(remoteDataSource: remote);
    final error = StateError('lost connection');
    final expectation = expectLater(
      repository.watchMyRoomInviteChanges(userId: 'me'),
      emitsInOrder([null, emitsError(same(error)), null, emitsDone]),
    );
    remote.signals
      ..add(null)
      ..addError(error)
      ..add(null);
    await remote.signals.close();
    await expectation;
    expect(remote.watchedUser, 'me');
  });
}
