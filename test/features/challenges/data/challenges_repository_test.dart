import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/challenges/data/datasources/challenges_remote_data_source.dart';
import 'package:guess_party/features/challenges/data/models/weekly_challenges_model.dart';
import 'package:guess_party/features/challenges/data/repositories/challenges_repository_impl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../challenges_test_data.dart';

class _Remote extends Fake implements ChallengesRemoteDataSource {
  Object? error;
  Object? payload;
  int calls = 0;

  @override
  Future<WeeklyChallengesModel> sync() async {
    calls++;
    if (error case final Object error) throw error;
    return WeeklyChallengesModel.fromJson(payload);
  }
}

void main() {
  late _Remote remote;
  late ChallengesRepositoryImpl repository;

  setUp(() {
    remote = _Remote()..payload = challengesJson();
    repository = ChallengesRepositoryImpl(remoteDataSource: remote);
  });

  test('returns the current week', () async {
    final result = await repository.sync();

    expect(remote.calls, 1);
    expect(result.getOrElse(() => throw StateError('failed')).streak, 2);
  });

  final errors = <String, (Object, AppErrorCode)>{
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
      final result = await repository.sync();
      expect(result.fold((f) => f.code, (_) => null), entry.value.$2);
    });
  }

  test(
    'a payload that does not add up becomes a failure, not a throw',
    () async {
      remote.payload = {'challenges': 'many'};
      final result = await repository.sync();
      expect(result.fold((f) => f.code, (_) => null), AppErrorCode.unknown);
    },
  );
}
