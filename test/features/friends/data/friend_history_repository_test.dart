import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/friends/data/datasources/friends_remote_data_source.dart';
import 'package:guess_party/features/friends/data/models/friend_history_model.dart';
import 'package:guess_party/features/friends/data/repositories/friends_repository_impl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'friend_history_test_data.dart';

class _Remote extends Fake implements FriendsRemoteDataSource {
  Object? error;
  Object? payload;
  String? requestedFriend;

  @override
  Future<FriendHistoryModel> getHistory(String friendId) async {
    requestedFriend = friendId;
    if (error case final Object error) throw error;
    return FriendHistoryModel.fromJson(payload);
  }
}

void main() {
  late _Remote remote;
  late FriendsRepositoryImpl repository;

  setUp(() {
    remote = _Remote()..payload = historyJson();
    repository = FriendsRepositoryImpl(remoteDataSource: remote);
  });

  test('returns the history of the requested friend', () async {
    final result = await repository.getHistory('f1');

    expect(remote.requestedFriend, 'f1');
    expect(result.getOrElse(() => throw StateError('failed')).games, 7);
  });

  final errors = <String, (Object, AppErrorCode)>{
    'NOT_FRIENDS': (
      PostgrestException(message: 'NOT_FRIENDS', code: '42501'),
      AppErrorCode.notFriends,
    ),
    'AUTH_REQUIRED': (
      PostgrestException(message: 'AUTH_REQUIRED', code: '28000'),
      AppErrorCode.authRequired,
    ),
    'timeout': (TimeoutException('slow'), AppErrorCode.network),
    'malformed data': (const FormatException('bad'), AppErrorCode.unknown),
  };

  for (final entry in errors.entries) {
    test('maps ${entry.key} to a stable failure code', () async {
      remote.error = entry.value.$1;
      final result = await repository.getHistory('f1');
      expect(result.fold((f) => f.code, (_) => null), entry.value.$2);
    });
  }

  test(
    'a payload that does not add up becomes an error, not a crash',
    () async {
      remote.payload = historyJson(overrides: {'level': 9});
      final result = await repository.getHistory('f1');
      expect(result.isLeft(), isTrue);
      expect(result.fold((f) => f.code, (_) => null), AppErrorCode.unknown);
    },
  );
}
