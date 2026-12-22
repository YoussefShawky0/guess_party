import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/challenges/data/models/weekly_challenges_model.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';

Map<String, Object?> challengeJson(
  String key, {
  Object? progress = 0,
  Object? target = 5,
  Object? earned = false,
}) => {'key': key, 'progress': progress, 'target': target, 'earned': earned};

/// The example of the plan: one of three done, `spot_impostor` just earned.
Map<String, Object?> challengesJson({
  Map<String, Object?> overrides = const {},
}) => {
  'week_start': '2026-12-19',
  'ends_in_seconds': 262800,
  'streak': 2,
  'earned_count': 1,
  'challenges': [
    challengeJson('play_rounds', progress: 4, target: 5),
    challengeJson('spot_impostor', progress: 2, target: 2, earned: true),
    challengeJson('different_players', progress: 0, target: 3),
  ],
  'newly_earned': <String>[],
  ...overrides,
};

WeeklyChallenges sampleChallenges({
  Map<String, Object?> overrides = const {},
}) => WeeklyChallengesModel.fromJson(challengesJson(overrides: overrides));

/// Everything done, `spot_impostor` and the others announced.
Map<String, Object?> perfectJson({List<String> newly = const []}) =>
    challengesJson(
      overrides: {
        'earned_count': 3,
        'ends_in_seconds': 7200,
        'challenges': [
          challengeJson('play_rounds', progress: 5, target: 5, earned: true),
          challengeJson('spot_impostor', progress: 2, target: 2, earned: true),
          challengeJson(
            'different_players',
            progress: 3,
            target: 3,
            earned: true,
          ),
        ],
        'newly_earned': newly,
      },
    );

Either<Failure, WeeklyChallenges> failed(AppErrorCode code) =>
    Left(ServerFailure('test failure', code: code));

/// Answers each `sync` with the next queued answer, or waits on a gate.
class FakeChallengesRepository implements ChallengesRepository {
  /// One completer per call; complete them from the test.
  final List<Completer<Either<Failure, WeeklyChallenges>>> calls = [];

  /// When set, `sync` answers at once with it instead of waiting.
  Either<Failure, WeeklyChallenges>? answer;

  @override
  ResultFuture<WeeklyChallenges> sync() {
    final immediate = answer;
    if (immediate != null) {
      calls.add(Completer()..complete(immediate));
      return Future.value(immediate);
    }
    final completer = Completer<Either<Failure, WeeklyChallenges>>();
    calls.add(completer);
    return completer.future;
  }
}

/// A cubit that never touches a repository: tests set its state.
class FakeChallengesCubit extends ChallengesCubit {
  FakeChallengesCubit({ChallengesState initial = const ChallengesState()})
    : super(repository: FakeChallengesRepository()) {
    if (initial != const ChallengesState()) emit(initial);
  }

  int loads = 0;

  /// Emitted by the next [load]; null leaves the state alone.
  ChallengesState? stateOnLoad;

  void setState(ChallengesState state) => emit(state);

  @override
  Future<void> load() async {
    loads++;
    final next = stateOnLoad;
    if (next != null) emit(next);
  }
}

/// A cubit whose [load] throws, like a broken factory would.
class ThrowingChallengesCubit extends ChallengesCubit {
  ThrowingChallengesCubit() : super(repository: FakeChallengesRepository());

  @override
  Future<void> load() => throw StateError('boom');
}
