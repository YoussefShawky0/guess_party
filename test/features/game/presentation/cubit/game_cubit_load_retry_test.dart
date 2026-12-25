import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';

import 'game_cubit_characterization_test.dart'
    show CharacterizationGameRepository, FixedServerClock;

const _networkFailure = ServerFailure(
  'Network is unreachable',
  code: AppErrorCode.network,
);

void main() {
  late CharacterizationGameRepository repository;
  late GameCubit cubit;
  late List<GameState> states;

  GameCubit buildCubit(List<Duration> delays) => GameCubit(
    gameRepository: repository,
    timeSyncService: TimeSyncService(FixedServerClock()),
    loadRetryDelays: delays,
  );

  setUp(() {
    repository = CharacterizationGameRepository();
    states = [];
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
    await repository.dispose();
  });

  Future<void> load() =>
      cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');

  test(
    'network failure then success loads without emitting an error',
    () async {
      cubit = buildCubit(const [Duration.zero, Duration.zero, Duration.zero]);
      cubit.stream.listen(states.add);
      repository.getGameStateFailures.add(_networkFailure);

      await load();
      await Future<void>.delayed(Duration.zero);

      expect(repository.getGameStateCalls, 2);
      expect(states.map((s) => s.runtimeType), [GameLoading, GameLoaded]);
    },
  );

  test('network failure on every attempt ends in GameError(network)', () async {
    cubit = buildCubit(const [Duration.zero, Duration.zero, Duration.zero]);
    cubit.stream.listen(states.add);
    repository.getGameStateFailures.addAll(List.filled(10, _networkFailure));

    await load();
    await Future<void>.delayed(Duration.zero);

    expect(repository.getGameStateCalls, 4);
    expect(states.map((s) => s.runtimeType), [GameLoading, GameError]);
    expect((cubit.state as GameError).code, AppErrorCode.network);
  });

  test('non-network failure is not retried', () async {
    cubit = buildCubit(const [Duration.zero, Duration.zero, Duration.zero]);
    repository.getGameStateFailures.addAll(
      List.filled(
        10,
        const ServerFailure('gone', code: AppErrorCode.roomNotFound),
      ),
    );

    await load();

    expect(repository.getGameStateCalls, 1);
    expect(cubit.state, isA<GameError>());
    expect((cubit.state as GameError).code, AppErrorCode.roomNotFound);
  });

  test('closing cancels the pending retry timer immediately', () async {
    const backoff = Duration(minutes: 1);
    cubit = buildCubit(const [backoff]);
    repository.getGameStateFailures.add(_networkFailure);

    Timer? retryTimer;
    final loading = runZoned(
      load,
      zoneSpecification: ZoneSpecification(
        createTimer: (_, parent, zone, duration, callback) {
          final timer = parent.createTimer(zone, duration, callback);
          if (duration == backoff) retryTimer = timer;
          return timer;
        },
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect(retryTimer?.isActive, isTrue);
    await cubit.close();
    try {
      expect(retryTimer?.isActive, isFalse);
      await loading;
      expect(repository.getGameStateCalls, 1);
    } finally {
      retryTimer?.cancel();
    }
  });

  test(
    'closing during the retry delay stops further calls and emits',
    () async {
      cubit = buildCubit(const [Duration(milliseconds: 50)]);
      cubit.stream.listen(states.add);
      repository.getGameStateFailures.addAll(List.filled(10, _networkFailure));

      final loading = load();
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await cubit.close();
      await loading;
      await Future<void>.delayed(const Duration(milliseconds: 80));

      expect(repository.getGameStateCalls, 1);
      expect(states.map((s) => s.runtimeType), [GameLoading]);
    },
  );
}
