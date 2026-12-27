import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';

import '../../../helpers/recording_analytics.dart';
import '../challenges_test_data.dart';

void main() {
  late FakeChallengesRepository repository;
  late RecordingAnalytics analytics;
  late ChallengesCubit cubit;
  final first = sampleChallenges();
  final second = sampleChallenges(overrides: {'streak': 3});
  final announcing = sampleChallenges(
    overrides: {
      'newly_earned': ['spot_impostor'],
    },
  );

  setUp(() {
    repository = FakeChallengesRepository();
    analytics = RecordingAnalytics();
    cubit = ChallengesCubit(repository: repository, analytics: analytics);
    addTearDown(cubit.close);
  });

  test('loads the week', () async {
    final load = cubit.load();
    expect(cubit.state.isLoading, isTrue);
    expect(cubit.state.data, isNull);

    repository.calls.single.complete(Right(first));
    await load;

    expect(cubit.state.data, first);
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.loadError, isNull);
    expect(cubit.state.announcement, isNull);
    expect(analytics.events, isEmpty);
  });

  test(
    'a reload keeps the data on screen until the new data arrives',
    () async {
      final firstLoad = cubit.load();
      repository.calls.last.complete(Right(first));
      await firstLoad;

      final reload = cubit.load();
      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.data, first);

      repository.calls.last.complete(Right(second));
      await reload;
      expect(cubit.state.data, second);
    },
  );

  test('a failure keeps the data and reports the code', () async {
    final firstLoad = cubit.load();
    repository.calls.last.complete(Right(first));
    await firstLoad;

    final reload = cubit.load();
    repository.calls.last.complete(failed(AppErrorCode.network));
    await reload;

    expect(cubit.state.data, first);
    expect(cubit.state.loadError, AppErrorCode.network);
    expect(cubit.state.dataIfCurrent, isNull);
    expect(cubit.state.isLoading, isFalse);

    // The next load clears the error.
    final retry = cubit.load();
    expect(cubit.state.loadError, isNull);
    repository.calls.last.complete(Right(second));
    await retry;
    expect(cubit.state.dataIfCurrent, second);
  });

  test('a first failure leaves no data', () async {
    final load = cubit.load();
    repository.calls.single.complete(failed(AppErrorCode.authRequired));
    await load;

    expect(cubit.state.data, isNull);
    expect(cubit.state.loadError, AppErrorCode.authRequired);
  });

  test('loads that overlap share one request and lose nothing', () async {
    final a = cubit.load();
    final b = cubit.load();
    expect(repository.calls, hasLength(1));

    repository.calls.single.complete(Right(announcing));
    await Future.wait([a, b]);

    expect(cubit.state.announcement?.keys, [ChallengeKey.spotImpostor]);

    // Once the request is over a new load asks again.
    final c = cubit.load();
    expect(repository.calls, hasLength(2));
    repository.calls.last.complete(Right(second));
    await c;
  });

  test(
    'refreshes rewards after a single sync keeps its announcement',
    () async {
      var refreshes = 0;
      final syncingCubit = ChallengesCubit(
        repository: repository,
        refreshRewards: () async {
          refreshes++;
        },
      );
      addTearDown(syncingCubit.close);

      final firstLoad = syncingCubit.load();
      final overlapping = syncingCubit.load();
      expect(refreshes, 0);

      repository.calls.single.complete(Right(announcing));
      await Future.wait([firstLoad, overlapping]);
      expect(refreshes, 1);
      expect(syncingCubit.state.announcement?.keys, [
        ChallengeKey.spotImpostor,
      ]);
    },
  );

  test('newly earned is announced and tracked once per key', () async {
    var load = cubit.load();
    repository.calls.last.complete(Right(announcing));
    await load;

    final announcement = cubit.state.announcement!;
    expect(announcement.keys, [ChallengeKey.spotImpostor]);
    expect(analytics.names, ['challenge_completed']);
    expect(analytics.events.single.params, {'key': 'spot_impostor'});

    // Even if the same answer came again, it is not said again.
    load = cubit.load();
    repository.calls.last.complete(Right(announcing));
    await load;
    expect(cubit.state.announcement, announcement);
    expect(analytics.names, ['challenge_completed']);

    // A later load without news keeps the old announcement untouched.
    load = cubit.load();
    repository.calls.last.complete(Right(second));
    await load;
    expect(cubit.state.announcement, announcement);
  });

  test('every new key is tracked, in the server order', () async {
    final both = sampleChallenges(
      overrides: {
        'earned_count': 2,
        'challenges': [
          challengeJson('play_rounds', progress: 5, earned: true),
          challengeJson('spot_impostor', progress: 2, target: 2, earned: true),
          challengeJson('different_players', target: 3),
        ],
        'newly_earned': ['play_rounds', 'spot_impostor'],
      },
    );
    final load = cubit.load();
    repository.calls.single.complete(Right(both));
    await load;

    expect(cubit.state.announcement?.keys, [
      ChallengeKey.playRounds,
      ChallengeKey.spotImpostor,
    ]);
    expect(analytics.events.map((e) => e.params['key']), [
      'play_rounds',
      'spot_impostor',
    ]);
  });

  test('a new week announces the same key again', () async {
    var load = cubit.load();
    repository.calls.last.complete(Right(announcing));
    await load;
    final firstId = cubit.state.announcement!.id;

    load = cubit.load();
    repository.calls.last.complete(
      Right(
        sampleChallenges(
          overrides: {
            'week_start': '2026-12-26',
            'newly_earned': ['spot_impostor'],
          },
        ),
      ),
    );
    await load;

    expect(cubit.state.announcement!.id, greaterThan(firstId));
    expect(analytics.names, ['challenge_completed', 'challenge_completed']);
  });

  test('trackViewed sends one event without parameters', () {
    cubit.trackViewed();
    expect(analytics.names, ['challenges_viewed']);
    expect(analytics.events.single.params, isEmpty);
  });

  test('a response after close keeps the state but still tracks', () async {
    final load = cubit.load();
    await cubit.close();
    repository.calls.single.complete(Right(announcing));
    await load;

    // The server will not repeat newly_earned, so the event must not be lost.
    expect(cubit.state.data, isNull);
    expect(cubit.state.announcement, isNull);
    expect(analytics.names, ['challenge_completed']);
    expect(analytics.events.single.params, {'key': 'spot_impostor'});
  });
}
