import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/finalize_voting_result.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart'
    as entity;
import 'package:guess_party/features/game/domain/entities/local_role_reveal_bundle.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_data.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/entities/online_round_unavailable.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';

import '../../../../helpers/game_test_fixtures.dart';

void main() {
  late CharacterizationGameRepository repository;
  late GameCubit cubit;

  setUp(() {
    repository = CharacterizationGameRepository();
    cubit = GameCubit(
      gameRepository: repository,
      timeSyncService: TimeSyncService(FixedServerClock()),
    );
    cubit.emit(GameLoaded(phase2GameState()));
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
    await repository.dispose();
  });

  test('resume reaches standings when the round is unavailable', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    repository.getGameStateFailures.add(
      const OnlineRoundUnavailable(
        players: phase2Players,
        finished: true,
        roundNumber: 1,
      ),
    );
    await cubit.refreshGameStateOnResume(roomId: 'room-1', maxRetries: 1);
    expect(cubit.state, isA<GameEnded>());
    expect(repository.roomPlayersCalls, 1);
  });

  test(
    'resume hides an excluded round and joins when the room advances',
    () async {
      await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
      repository.getGameStateFailures.add(
        const OnlineRoundUnavailable(
          players: phase2Players,
          finished: false,
          roundNumber: 2,
        ),
      );
      await cubit.refreshGameStateOnResume(roomId: 'room-1', maxRetries: 1);
      expect((cubit.state as GameWaitingForRound).roundNumber, 2);
      repository.resumeSnapshotGate = Completer<entity.GameState>()
        ..complete(
          phase2GameState().copyWith(
            currentRound: phase2Round(id: 'round-3', roundNumber: 3),
          ),
        );
      repository.roomStatusController.add('active');
      await Future<void>.delayed(Duration.zero);
      expect((cubit.state as GameLoaded).gameState.currentRound.id, 'round-3');
    },
  );

  test('online resume synchronizes the clock again', () async {
    final clock = FixedServerClock();
    final game = GameCubit(
      gameRepository: repository,
      timeSyncService: TimeSyncService(clock),
    );
    addTearDown(game.close);
    await game.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    expect(clock.calls, 1);
    await game.refreshGameStateOnResume(roomId: 'room-1');
    expect(clock.calls, 2);
  });

  test('shared-device resume synchronizes the clock again', () async {
    final clock = FixedServerClock();
    final game = GameCubit(
      gameRepository: repository,
      timeSyncService: TimeSyncService(clock),
    );
    addTearDown(game.close);
    await game.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    game.emit(GameLoaded(phase2GameState().copyWith(gameMode: 'local')));
    final calls = clock.calls;
    await game.refreshGameStateOnResume(roomId: 'room-1');
    expect(clock.calls, calls + 1);
  });

  test(
    'a wall-clock set back preserves the estimate and starts a new sync',
    () async {
      final clock = FixedServerClock();
      var wallTime = DateTime.utc(2026, 7, 13);
      final service = TimeSyncService(clock, wallNow: () => wallTime);
      await service.syncWithServer();
      final before = service.serverTime;

      wallTime = wallTime.subtract(const Duration(hours: 1));
      expect(
        service.serverTime.difference(before).abs(),
        lessThan(const Duration(seconds: 2)),
      );
      expect(clock.calls, 2);
      await service.syncWithServer();
      expect(clock.calls, 2);
    },
  );

  test(
    'a stream error refreshes the snapshot and attaches a new listener',
    () async {
      await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
      await Future<void>.delayed(Duration.zero);
      repository.roundsController.addError(StateError('stream unavailable'));
      await Future<void>.delayed(Duration.zero);

      expect((cubit.state as GameLoaded).isReconnecting, isTrue);
      expect(repository.getGameStateCalls, 2);
      expect(repository.regressionWatchedRoundIds, ['round-1', 'round-1']);

      repository.roundsController.add(phase2Round());
      await Future<void>.delayed(Duration.zero);
      expect((cubit.state as GameLoaded).isReconnecting, isFalse);
    },
  );

  test('finalize reads the results when realtime is silent', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    cubit.emit(
      GameLoaded(
        phase2GameState().copyWith(
          currentRound: phase2Round().copyWith(phase: GamePhase.voting),
        ),
      ),
    );
    repository.resumeSnapshotGate = Completer<entity.GameState>()
      ..complete(
        phase2GameState().copyWith(
          currentRound: phase2Round().copyWith(phase: GamePhase.results),
        ),
      );
    await cubit.finalizeVoting('round-1', 'timer');
    expect(
      (cubit.state as GameLoaded).gameState.currentRound.phase,
      GamePhase.results,
    );
  });

  test(
    'an accepted finalize keeps reading when the first read fails',
    () async {
      await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
      cubit.emit(
        GameLoaded(
          phase2GameState().copyWith(
            currentRound: phase2Round().copyWith(phase: GamePhase.voting),
          ),
        ),
      );
      final reads = repository.getGameStateCalls;
      repository.getGameStateFailures.add(const ServerFailure('read failed'));
      repository.resumeSnapshotGate = Completer<entity.GameState>()
        ..complete(
          phase2GameState().copyWith(
            currentRound: phase2Round().copyWith(phase: GamePhase.results),
          ),
        );

      expect(await cubit.finalizeVoting('round-1', 'timer'), isTrue);
      expect(
        (cubit.state as GameLoaded).gameState.currentRound.phase,
        GamePhase.voting,
      );
      await Future<void>.delayed(const Duration(milliseconds: 1200));

      expect(
        (cubit.state as GameLoaded).gameState.currentRound.phase,
        GamePhase.results,
      );
      expect(repository.getGameStateCalls, reads + 2);
      expect(repository.finalizeCalls, 1);
    },
  );

  test('late resume cannot restore an old round or its subscription', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    repository.resumeSnapshotGate = Completer<entity.GameState>();
    final refreshing = cubit.refreshGameStateOnResume(roomId: 'room-1');
    await cubit.createNewRound(roomId: 'room-1', roundNumber: 2);
    repository.resumeSnapshotGate!.complete(phase2GameState());
    await refreshing;
    await Future<void>.delayed(Duration.zero);

    final current = cubit.state as GameLoaded;
    expect(current.gameState.currentRound.id, 'round-2');
    expect(current.isReconnecting, isFalse);
    expect(repository.regressionWatchedRoundIds.last, 'round-2');
  });

  test('delayed hints cannot undo voting or results', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    await Future<void>.delayed(Duration.zero);
    final phases = <GamePhase>[];
    final listener = cubit.stream.listen((state) {
      if (state is GameLoaded) phases.add(state.gameState.currentRound.phase);
    });
    addTearDown(listener.cancel);

    for (final phase in [
      GamePhase.voting,
      GamePhase.hints,
      GamePhase.results,
      GamePhase.hints,
    ]) {
      repository.roundsController.add(phase2Round(phase: phase));
      await Future<void>.delayed(Duration.zero);
    }
    expect(phases, [GamePhase.voting, GamePhase.results]);
  });

  test('lower revisions cannot replace same-phase round data', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    await Future<void>.delayed(Duration.zero);
    final voting = phase2Round(phase: GamePhase.voting);
    final newer = voting.copyWith(
      revision: 7,
      playerVotes: const {'host-player': 'guest-player'},
    );
    repository.roundsController.add(newer);
    await Future<void>.delayed(Duration.zero);
    repository.roundsController.add(voting.copyWith(revision: 6));
    await Future<void>.delayed(Duration.zero);

    expect((cubit.state as GameLoaded).gameState.currentRound, newer);
  });

  test('a late unversioned advance reply cannot erase a newer vote', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    await Future<void>.delayed(Duration.zero);
    repository.advanceGate = Completer<void>();
    final advancing = cubit.progressPhase('round-1');
    final voted = phase2Round(phase: GamePhase.voting).copyWith(
      revision: 7,
      playerVotes: const {'host-player': 'guest-player'},
      submittedVoteCount: 1,
    );
    repository.roundsController.add(voted);
    await Future<void>.delayed(Duration.zero);
    repository.advanceGate!.complete();
    await advancing;

    expect((cubit.state as GameLoaded).gameState.currentRound, voted);
  });

  test('the advance reply moves the phase when realtime is silent', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    await cubit.progressPhase('round-1');

    expect(
      (cubit.state as GameLoaded).gameState.currentRound.phase,
      GamePhase.voting,
    );
  });

  test('resume keeps a newer same-phase round but applies the host '
      'migration and restores the streams', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'guest-user');
    await Future<void>.delayed(Duration.zero);
    final watchesBefore = repository.regressionWatchedRoundIds.length;
    final gate = repository.resumeSnapshotGate = Completer<entity.GameState>();
    final refreshing = cubit.refreshGameStateOnResume(roomId: 'room-1');
    final newer = phase2Round().copyWith(
      revision: 7,
      playerHints: const {'host-player': 'striped'},
    );
    repository.roundsController.add(newer);
    await Future<void>.delayed(Duration.zero);
    gate.complete(
      phase2GameState().copyWith(
        players: const [
          Player(
            id: 'host-player',
            roomId: 'room-1',
            userId: 'host-user',
            username: 'Host',
            score: 0,
            isHost: false,
            isOnline: false,
          ),
          Player(
            id: 'guest-player',
            roomId: 'room-1',
            userId: 'guest-user',
            username: 'Guest',
            score: 0,
            isHost: true,
            isOnline: true,
          ),
        ],
      ),
    );
    await refreshing;
    await Future<void>.delayed(Duration.zero);

    final current = cubit.state as GameLoaded;
    expect(current.gameState.currentRound, newer);
    expect(current.isReconnecting, isFalse);
    expect(
      current.gameState.players.singleWhere((p) => p.isHost).id,
      'guest-player',
    );
    expect(repository.regressionWatchedRoundIds.length, watchesBefore + 1);
    expect(repository.regressionWatchedRoundIds.last, 'round-1');
  });

  test('account switch discards the former account resume answer', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    final gate = repository.resumeSnapshotGate = Completer<entity.GameState>();
    final stale = cubit.refreshGameStateOnResume(roomId: 'room-1');
    repository.resumeSnapshotGate = Completer<entity.GameState>()
      ..complete(
        phase2GameState(
          round: phase2Round().copyWith(imposterPlayerId: null),
        ).copyWith(currentPlayerId: 'guest-player'),
      );
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'guest-user');
    gate.complete(phase2GameState());
    await stale;
    expect(
      (cubit.state as GameLoaded).gameState.currentPlayerId,
      'guest-player',
    );
    expect(
      (cubit.state as GameLoaded).gameState.currentRound.imposterPlayerId,
      isNull,
    );
  });

  test('late finalize cannot overwrite the next round scores', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    repository.finalizeGate = Completer<void>();
    final finalizing = cubit.finalizeVoting('round-1', 'all_votes');
    await cubit.createNewRound(roomId: 'room-1', roundNumber: 2);
    repository.playersController.add([
      const Player(
        id: 'host-player',
        roomId: 'room-1',
        userId: 'host-user',
        username: 'Host',
        score: 20,
        isHost: true,
        isOnline: true,
      ),
      phase2Players.last,
    ]);
    await Future<void>.delayed(Duration.zero);
    repository.finalizeGate!.complete();
    await finalizing;

    final current = (cubit.state as GameLoaded).gameState;
    expect(current.currentRound.id, 'round-2');
    expect(current.playerScores['host-player'], 20);
  });

  test('hint command delegates once and preserves loaded state', () async {
    await cubit.sendHint(
      roundId: 'round-1',
      playerId: 'host-player',
      hint: 'striped',
    );

    expect(repository.hintCalls, 1);
    expect(cubit.state, isA<GameLoaded>());
  });

  test('vote command delegates once for a different player', () async {
    final accepted = await cubit.sendVote(
      roundId: 'round-1',
      voterId: 'host-player',
      votedPlayerId: 'guest-player',
    );

    expect(accepted, isTrue);
    expect(repository.voteCalls, 1);
    expect(cubit.state, isA<GameLoaded>());
  });

  test(
    'double vote tap sends one write while the response is pending',
    () async {
      final gate = repository.voteGate = Completer<void>();
      Future<bool> vote() => cubit.sendVote(
        roundId: 'round-1',
        voterId: 'host-player',
        votedPlayerId: 'guest-player',
      );
      final first = vote();
      final second = vote();
      gate.complete();
      await Future.wait([first, second]);
      expect(repository.voteCalls, 1);
    },
  );

  test('double next-round tap sends one round creation', () async {
    final first = cubit.createNewRound(roomId: 'room-1', roundNumber: 2);
    final second = cubit.createNewRound(roomId: 'room-1', roundNumber: 2);
    expect(await Future.wait([first, second]), [true, false]);
    expect(repository.nextRoundCalls, 1);
  });

  test('concurrent finalization requests are coalesced by round id', () async {
    repository.finalizeGate = Completer<void>();

    final first = cubit.finalizeVoting('round-1', 'all_votes');
    final second = cubit.finalizeVoting('round-1', 'all_votes');
    repository.finalizeGate!.complete();
    await Future.wait([first, second]);

    expect(repository.finalizeCalls, 1);
    expect(
      (cubit.state as GameLoaded).gameState.playerScores['host-player'],
      2,
    );
  });

  test('next round command replaces current round on success', () async {
    final succeeded = await cubit.createNewRound(
      roomId: 'room-1',
      roundNumber: 2,
    );

    expect(succeeded, isTrue);
    expect(repository.nextRoundCalls, 1);
    expect((cubit.state as GameLoaded).gameState.currentRound.roundNumber, 2);
  });

  test('finish command emits current GameEnded behavior', () async {
    await cubit.finishGame('room-1');

    expect(repository.finishCalls, 1);
    expect(cubit.state, isA<GameEnded>());
  });

  test('online game owns exactly three replaceable session streams', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    await Future<void>.delayed(Duration.zero);
    expect(cubit.activeOnlineGameSubscriptionCount, 3);

    await cubit.refreshGameStateOnResume(roomId: 'room-1', maxRetries: 1);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.activeOnlineGameSubscriptionCount, 3);

    await cubit.close();
    expect(cubit.activeOnlineGameSubscriptionCount, 0);
  });

  test(
    'hint failure while loaded keeps the game with an inline message',
    () async {
      repository.hintFailure = const ServerFailure(
        'hint rejected',
        code: AppErrorCode.hostRequired,
      );

      await cubit.sendHint(
        roundId: 'round-1',
        playerId: 'host-player',
        hint: 'striped',
      );

      expect(cubit.state, isA<GameLoaded>());
      expect(
        (cubit.state as GameLoaded).nonFatalError,
        AppErrorCode.hostRequired,
      );
    },
  );

  test(
    'vote failure while loaded keeps the game with an inline message',
    () async {
      repository.voteFailure = const ServerFailure(
        'phase already ended',
        code: AppErrorCode.wrongPhase,
      );

      final accepted = await cubit.sendVote(
        roundId: 'round-1',
        voterId: 'host-player',
        votedPlayerId: 'guest-player',
      );

      expect(accepted, isFalse);
      expect(cubit.state, isA<GameLoaded>());
      expect(
        (cubit.state as GameLoaded).nonFatalError,
        AppErrorCode.wrongPhase,
      );
    },
  );

  test('self vote is reported by code, locally and from the server', () async {
    final blocked = await cubit.sendVote(
      roundId: 'round-1',
      voterId: 'host-player',
      votedPlayerId: 'host-player',
    );
    expect(blocked, isFalse);
    expect(repository.voteCalls, 0);
    expect((cubit.state as GameLoaded).nonFatalError, AppErrorCode.selfVote);

    repository.voteFailure = const ServerFailure(
      'votes_check',
      code: AppErrorCode.selfVote,
    );
    final rejected = await cubit.sendVote(
      roundId: 'round-1',
      voterId: 'host-player',
      votedPlayerId: 'guest-player',
    );
    expect(rejected, isFalse);
    expect(cubit.state, isA<GameLoaded>());
    expect((cubit.state as GameLoaded).nonFatalError, AppErrorCode.selfVote);
  });

  test('next round and finish failures keep the loaded game', () async {
    repository.nextRoundFailure = const ServerFailure(
      'round rejected',
      code: AppErrorCode.roundNotFound,
    );
    final succeeded = await cubit.createNewRound(
      roomId: 'room-1',
      roundNumber: 2,
    );
    expect(succeeded, isFalse);
    expect(cubit.state, isA<GameLoaded>());
    expect(
      (cubit.state as GameLoaded).nonFatalError,
      AppErrorCode.roundNotFound,
    );

    repository.finishFailure = const ServerFailure(
      'finish rejected',
      code: AppErrorCode.hostRequired,
    );
    await cubit.finishGame('room-1');
    expect(cubit.state, isA<GameLoaded>());
    expect(
      (cubit.state as GameLoaded).nonFatalError,
      AppErrorCode.hostRequired,
    );
  });

  test(
    'action failure without a loaded state falls back to GameError',
    () async {
      final fresh = GameCubit(
        gameRepository: repository,
        timeSyncService: TimeSyncService(FixedServerClock()),
      );
      repository.hintFailure = const ServerFailure('hint rejected');

      await fresh.sendHint(roundId: 'r', playerId: 'p', hint: 'h');

      expect(fresh.state, isA<GameError>());
      await fresh.close();
    },
  );

  test(
    'concurrent load and resume refresh leave one live set of streams',
    () async {
      await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
      await Future<void>.delayed(Duration.zero);

      await Future.wait([
        cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user'),
        cubit.refreshGameStateOnResume(roomId: 'room-1', maxRetries: 1),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(cubit.activeOnlineGameSubscriptionCount, 3);
      expect(repository.activePlayersListeners, 1);
      expect(repository.activeRoundListeners, 1);
      expect(repository.activeStatusListeners, 1);

      final states = <GameState>[];
      final subscription = cubit.stream.listen(states.add);
      repository.playersController.add(const [
        Player(
          id: 'host-player',
          roomId: 'room-1',
          userId: 'host-user',
          username: 'Renamed Host',
          score: 0,
          isHost: true,
          isOnline: true,
        ),
      ]);
      await Future<void>.delayed(Duration.zero);

      expect(states, hasLength(1));
      await subscription.cancel();

      await cubit.close();
      expect(repository.activePlayersListeners, 0);
      expect(repository.activeRoundListeners, 0);
      expect(repository.activeStatusListeners, 0);
    },
  );

  group('game over shows the final scores', () {
    const serverPlayers = <Player>[
      Player(
        id: 'host-player',
        roomId: 'room-1',
        userId: 'host-user',
        username: 'Host',
        score: 10,
        isHost: true,
        isOnline: true,
      ),
      Player(
        id: 'guest-player',
        roomId: 'room-1',
        userId: 'guest-user',
        username: 'Guest',
        score: 20,
        isHost: false,
        isOnline: true,
      ),
    ];

    for (final mode in ['online', 'local']) {
      test('finish reads the server scores once in $mode mode', () async {
        cubit.emit(GameLoaded(phase2GameState().copyWith(gameMode: mode)));
        repository.roomPlayers = const Right(serverPlayers);

        expect(await cubit.finishGame('room-1'), isTrue);

        final ended = cubit.state as GameEnded;
        expect(repository.roomPlayersCalls, 1);
        expect(ended.players, serverPlayers);
        expect(ended.playerScores, {'host-player': 10, 'guest-player': 20});
      });
    }

    test('a failed read keeps the scores on screen', () async {
      repository.roomPlayers = const Left(ServerFailure('read failed'));

      expect(await cubit.finishGame('room-1'), isTrue);

      final ended = cubit.state as GameEnded;
      expect(ended.players, phase2Players);
      expect(ended.playerScores, {'host-player': 0, 'guest-player': 0});
    });

    test('a slow read gives up and keeps the scores on screen', () async {
      final slow = GameCubit(
        gameRepository: repository,
        timeSyncService: TimeSyncService(FixedServerClock()),
        finalScoresTimeout: const Duration(milliseconds: 10),
      )..emit(GameLoaded(phase2GameState()));
      addTearDown(slow.close);
      repository
        ..roomPlayers = const Right(serverPlayers)
        ..roomPlayersGate = Completer<void>();

      expect(await slow.finishGame('room-1'), isTrue);

      expect((slow.state as GameEnded).players, phase2Players);
      repository.roomPlayersGate!.complete();
    });

    test('finish and the finished event together end the game once', () async {
      await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
      await Future<void>.delayed(Duration.zero);
      repository
        ..roomPlayers = const Right(serverPlayers)
        ..roomPlayersGate = Completer<void>();
      final endedStates = <GameEnded>[];
      final subscription = cubit.stream.listen((state) {
        if (state is GameEnded) endedStates.add(state);
      });

      final finishing = cubit.finishGame('room-1');
      repository.roomStatusController.add('finished');
      await Future<void>.delayed(Duration.zero);
      repository.roomPlayersGate!.complete();
      expect(await finishing, isTrue);
      await Future<void>.delayed(Duration.zero);

      expect(endedStates, hasLength(1));
      expect(endedStates.single.players, serverPlayers);
      expect(repository.roomPlayersCalls, 1);
      await subscription.cancel();
    });

    test('a refused finish reads nothing and reports false', () async {
      repository.finishFailure = const ServerFailure(
        'finish rejected',
        code: AppErrorCode.hostRequired,
      );

      expect(await cubit.finishGame('room-1'), isFalse);

      expect(repository.roomPlayersCalls, 0);
      expect(cubit.state, isA<GameLoaded>());
    });
  });

  test('repeated finished room updates emit game end exactly once', () async {
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: 'host-user');
    await Future<void>.delayed(Duration.zero);
    final endedStates = <GameEnded>[];
    final subscription = cubit.stream.listen((state) {
      if (state is GameEnded) endedStates.add(state);
    });

    repository.roomStatusController.add('finished');
    repository.roomStatusController.add('finished');
    await Future<void>.delayed(Duration.zero);

    expect(endedStates, hasLength(1));
    await subscription.cancel();
  });

  test(
    'presence stream replaces host authority from repository state',
    () async {
      await cubit.createNewRound(roomId: 'room-1', roundNumber: 2);
      const migrated = <Player>[
        Player(
          id: 'host-player',
          roomId: 'room-1',
          userId: 'host-user',
          username: 'Former Host',
          score: 0,
          isHost: false,
          isOnline: true,
        ),
        Player(
          id: 'guest-player',
          roomId: 'room-1',
          userId: 'guest-user',
          username: 'New Host',
          score: 0,
          isHost: true,
          isOnline: true,
        ),
      ];

      repository.playersController.add(migrated);
      await Future<void>.delayed(Duration.zero);

      final players = (cubit.state as GameLoaded).gameState.players;
      expect(players.singleWhere((player) => player.isHost).id, 'guest-player');
      expect(
        players.singleWhere((player) => player.id == 'host-player').isHost,
        isFalse,
      );
    },
  );

  test(
    'closing cubit cancels presence subscription before late events',
    () async {
      await cubit.createNewRound(roomId: 'room-1', roundNumber: 2);
      final states = <GameState>[];
      final subscription = cubit.stream.listen(states.add);
      await cubit.close();
      final before = states.length;

      repository.playersController.add(phase2Players);
      await Future<void>.delayed(Duration.zero);

      expect(states.length, before);
      await subscription.cancel();
    },
  );
}

class FixedServerClock implements ServerClock {
  @override
  Future<DateTime> getServerTime() async {
    calls++;
    return DateTime.utc(2026, 7, 13);
  }

  int calls = 0;
}

class CharacterizationGameRepository implements GameRepository {
  int hintCalls = 0;
  int voteCalls = 0;
  int finalizeCalls = 0;
  int nextRoundCalls = 0;
  int finishCalls = 0;
  int getGameStateCalls = 0;

  /// Failures returned by successive `getGameState` calls, then success.
  final List<Failure> getGameStateFailures = [];
  Completer<void>? finalizeGate;
  Completer<void>? voteGate;
  Completer<entity.GameState>? resumeSnapshotGate;
  final regressionWatchedRoundIds = <String>[];
  Failure? hintFailure;
  Failure? voteFailure;
  Failure? nextRoundFailure;
  Failure? finishFailure;
  int activePlayersListeners = 0;
  int activeRoundListeners = 0;
  int activeStatusListeners = 0;
  final playersController = StreamController<List<Player>>.broadcast();
  final roundsController = StreamController<RoundInfo>.broadcast();
  final roomStatusController = StreamController<String>.broadcast();

  Future<void> dispose() async {
    await playersController.close();
    await roundsController.close();
    await roomStatusController.close();
  }

  @override
  Future<Either<Failure, void>> submitHint({
    required String roundId,
    required String playerId,
    required String hint,
  }) async {
    hintCalls++;
    if (hintFailure case final failure?) return Left(failure);
    return const Right(null);
  }

  @override
  Future<Either<Failure, void>> submitVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async {
    voteCalls++;
    await voteGate?.future;
    if (voteFailure case final failure?) return Left(failure);
    return const Right(null);
  }

  @override
  Future<Either<Failure, FinalizeVotingResult>> finalizeVoting({
    required String roundId,
    required String reason,
  }) async {
    finalizeCalls++;
    await finalizeGate?.future;
    return const Right(
      FinalizeVotingResult(
        roundId: 'round-1',
        phase: 'results',
        scores: {'host-player': 2},
        alreadyFinalized: false,
      ),
    );
  }

  @override
  Future<Either<Failure, RoundInfo>> createNextRound({
    required String roomId,
    required int expectedRoundNumber,
  }) async {
    nextRoundCalls++;
    if (nextRoundFailure case final failure?) return Left(failure);
    return Right(phase2Round(id: 'round-2', roundNumber: 2));
  }

  @override
  Future<Either<Failure, void>> finishGame({required String roomId}) async {
    finishCalls++;
    if (finishFailure case final failure?) return Left(failure);
    return const Right(null);
  }

  int roomPlayersCalls = 0;
  Either<Failure, List<Player>> roomPlayers = const Right(phase2Players);

  /// When set, `getRoomPlayers` waits for it.
  Completer<void>? roomPlayersGate;

  @override
  Future<Either<Failure, List<Player>>> getRoomPlayers({
    required String roomId,
  }) async {
    roomPlayersCalls++;
    await roomPlayersGate?.future;
    return roomPlayers;
  }

  Completer<void>? advanceGate;

  @override
  Future<Either<Failure, RoundInfo>> advanceToVoting({
    required String roundId,
  }) async {
    await advanceGate?.future;
    return Right(phase2Round(phase: GamePhase.voting));
  }

  @override
  Future<Either<Failure, void>> extendLocalRoleReveal({
    required String roundId,
    required int seconds,
  }) async => const Right(null);
  @override
  Future<Either<Failure, entity.GameState>> getGameState({
    required String roomId,
    required String currentPlayerId,
  }) async {
    getGameStateCalls++;
    if (getGameStateFailures.isNotEmpty) {
      return Left(getGameStateFailures.removeAt(0));
    }
    return Right(await resumeSnapshotGate?.future ?? phase2GameState());
  }

  @override
  Future<Either<Failure, RoundInfo>> getCurrentRound({
    required String roomId,
  }) async => Right(phase2Round());
  @override
  Future<Either<Failure, LocalRoleRevealBundle>> getLocalRoleRevealBundle({
    required String roundId,
  }) async => Left(const ServerFailure('unused'));
  @override
  Future<Either<Failure, LocalRoleRevealData>> getLocalRoleRevealData({
    required String roomId,
  }) async => Left(const ServerFailure('unused'));
  @override
  Stream<List<Player>> watchRoomPlayers({required String roomId}) =>
      _counted(playersController, () => activePlayersListeners++, () {
        activePlayersListeners--;
      });
  @override
  Stream<RoundInfo> watchRoundUpdates({required String roundId}) {
    regressionWatchedRoundIds.add(roundId);
    return _counted(roundsController, () => activeRoundListeners++, () {
      activeRoundListeners--;
    });
  }

  @override
  Stream<String> watchRoomStatus({required String roomId}) =>
      _counted(roomStatusController, () => activeStatusListeners++, () {
        activeStatusListeners--;
      });

  Stream<T> _counted<T>(
    StreamController<T> controller,
    void Function() onListen,
    void Function() onCancel,
  ) {
    return Stream<T>.multi((multi) {
      onListen();
      final subscription = controller.stream.listen(
        multi.add,
        onError: multi.addError,
        onDone: multi.close,
      );
      multi.onCancel = () {
        onCancel();
        return subscription.cancel();
      };
    });
  }

  @override
  Future<Either<Failure, void>> updateCurrentPlayerPresence({
    required String roomId,
    required String userId,
    required bool isOnline,
  }) async => const Right(null);
}
