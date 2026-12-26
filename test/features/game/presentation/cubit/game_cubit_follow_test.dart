import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart'
    as entity;
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';

import '../../../../helpers/game_test_fixtures.dart';
import 'game_cubit_characterization_test.dart'
    show CharacterizationGameRepository, FixedServerClock;

const _networkFailure = ServerFailure('offline', code: AppErrorCode.network);

const _cat = Character(
  id: 'char-2',
  name: 'قطة',
  emoji: '🐱',
  category: 'animals',
  difficulty: 'easy',
  isActive: true,
);

Player _player(String id, int score, {bool isHost = false}) => Player(
  id: id,
  roomId: 'room-1',
  userId: '$id-user',
  username: id,
  score: score,
  isHost: isHost,
);

/// Server side of one room: the current round, scores and a status stream
/// that replays the row on every subscribe, like Supabase `.stream()` does.
class FollowGameRepository extends CharacterizationGameRepository {
  RoundInfo serverRound = phase2Round();
  Map<String, int> serverScores = const {'host-player': 0, 'guest-player': 0};
  String gameMode = 'online';
  String viewerId = 'guest-player';

  int currentRoundCalls = 0;
  final List<Failure> currentRoundFailures = [];
  final List<Failure> gameStateFailures = [];
  final List<String> watchedRoundIds = [];

  /// Blocks only the next call, then clears itself.
  Completer<void>? currentRoundGate;
  Completer<void>? gameStateGate;

  /// Simulates the realtime `rooms` update that reaches the host while its own
  /// `createNextRound` request is still running.
  bool announceCreatedRound = false;

  @override
  Future<Either<Failure, RoundInfo>> getCurrentRound({
    required String roomId,
  }) async {
    currentRoundCalls++;
    final round = serverRound;
    final gate = currentRoundGate;
    currentRoundGate = null;
    await gate?.future;
    if (currentRoundFailures.isNotEmpty) {
      return Left(currentRoundFailures.removeAt(0));
    }
    return Right(round);
  }

  @override
  Future<Either<Failure, entity.GameState>> getGameState({
    required String roomId,
    required String currentPlayerId,
  }) async {
    getGameStateCalls++;
    final snapshot = entity.GameState(
      roomId: 'room-1',
      currentRound: serverRound,
      players: phase2Players,
      currentPlayerId: viewerId,
      totalRounds: 3,
      roundDuration: 60,
      playerScores: serverScores,
      gameMode: gameMode,
    );
    final gate = gameStateGate;
    gameStateGate = null;
    await gate?.future;
    if (gameStateFailures.isNotEmpty) {
      return Left(gameStateFailures.removeAt(0));
    }
    return Right(snapshot);
  }

  @override
  Future<Either<Failure, RoundInfo>> createNextRound({
    required String roomId,
    required int expectedRoundNumber,
  }) async {
    nextRoundCalls++;
    serverRound = phase2Round(id: 'round-2', roundNumber: 2);
    if (announceCreatedRound) roomStatusController.add('active');
    await Future<void>.delayed(Duration.zero);
    return Right(serverRound);
  }

  @override
  Stream<RoundInfo> watchRoundUpdates({required String roundId}) {
    watchedRoundIds.add(roundId);
    return super.watchRoundUpdates(roundId: roundId);
  }

  @override
  Stream<String> watchRoomStatus({required String roomId}) {
    final live = super.watchRoomStatus(roomId: roomId);
    return Stream<String>.multi((multi) {
      multi.add('active');
      final subscription = live.listen(multi.add, onError: multi.addError);
      multi.onCancel = subscription.cancel;
    });
  }
}

/// The follow-up chain has several awaits; drain them without real time.
Future<void> settle() async {
  for (var i = 0; i < 30; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

void main() {
  late FollowGameRepository repository;
  late GameCubit cubit;
  late List<GameState> states;
  late StreamSubscription<GameState> statesSubscription;

  GameLoaded loaded() => cubit.state as GameLoaded;
  RoundInfo round() => loaded().gameState.currentRound;

  Future<void> start({String viewer = 'guest-player'}) async {
    repository.viewerId = viewer;
    await cubit.loadGameState(roomId: 'room-1', currentPlayerId: '$viewer-u');
    await settle();
    states.clear();
  }

  setUp(() {
    repository = FollowGameRepository();
    cubit = GameCubit(
      gameRepository: repository,
      timeSyncService: TimeSyncService(FixedServerClock()),
      loadRetryDelays: const [Duration.zero, Duration.zero, Duration.zero],
    );
    states = [];
    statesSubscription = cubit.stream.listen(states.add);
  });

  tearDown(() async {
    await statesSubscription.cancel();
    if (!cubit.isClosed) await cubit.close();
    await repository.dispose();
  });

  group('guest follows the room to a new round', () {
    test('loads round 2 with character, scores and round stream', () async {
      await start();
      final loadsBefore = repository.getGameStateCalls;

      repository.serverRound = phase2Round(
        id: 'round-2',
        roundNumber: 2,
      ).copyWith(character: _cat);
      repository.serverScores = const {'host-player': 10, 'guest-player': 20};
      repository.roomStatusController.add('active');
      await settle();

      expect(round().id, 'round-2');
      expect(round().character, _cat);
      expect(loaded().gameState.playerScores, {
        'host-player': 10,
        'guest-player': 20,
      });
      expect(repository.getGameStateCalls, loadsBefore + 1);
      expect(states.whereType<GameLoading>(), isEmpty);
      expect(repository.watchedRoundIds.last, 'round-2');
      expect(repository.activeRoundListeners, 1);
      expect(cubit.activeOnlineGameSubscriptionCount, 3);
    });

    test('same round event does nothing', () async {
      await start();
      final loadsBefore = repository.getGameStateCalls;

      repository.roomStatusController.add('active');
      await settle();

      expect(repository.getGameStateCalls, loadsBefore);
      expect(states, isEmpty);
    });

    test('a lower round is ignored', () async {
      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      await start();
      final loadsBefore = repository.getGameStateCalls;

      repository.serverRound = phase2Round(id: 'round-1', roundNumber: 1);
      repository.roomStatusController.add('active');
      await settle();

      expect(repository.getGameStateCalls, loadsBefore);
      expect(round().id, 'round-2');
    });

    test('an event during a running check causes one more check', () async {
      await start();
      final callsBefore = repository.currentRoundCalls;
      final gate = repository.currentRoundGate = Completer<void>();

      repository.roomStatusController.add('active');
      await settle();
      // The running check already read round 1; round 2 appears meanwhile.
      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      repository.roomStatusController.add('active');
      repository.roomStatusController.add('active');
      await settle();
      expect(repository.currentRoundCalls, callsBefore + 1);

      gate.complete();
      await settle();

      expect(round().id, 'round-2');
    });

    test('failed requests are retried, then the round is followed', () async {
      await start();
      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      repository.currentRoundFailures.add(_networkFailure);
      repository.gameStateFailures.add(_networkFailure);

      repository.roomStatusController.add('active');
      await settle();

      expect(round().id, 'round-2');
      expect(states.whereType<GameError>(), isEmpty);
      expect(states.whereType<GameLoaded>().map((s) => s.nonFatalError), [
        null,
      ]);
    });

    test('gives up silently after the retries are used', () async {
      await start();
      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      repository.currentRoundFailures.addAll(List.filled(4, _networkFailure));
      final callsBefore = repository.currentRoundCalls;

      repository.roomStatusController.add('active');
      await settle();

      expect(repository.currentRoundCalls, callsBefore + 4);
      expect(round().id, 'round-1');
      expect(states, isEmpty);
    });

    test('shared-device mode ignores room events', () async {
      repository.gameMode = 'local';
      await start();
      final callsBefore = repository.currentRoundCalls;

      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      repository.roomStatusController.add('active');
      await settle();

      expect(repository.currentRoundCalls, callsBefore);
      expect(round().id, 'round-1');
    });

    test('closing during the round request stops everything', () async {
      await start();
      final loadsBefore = repository.getGameStateCalls;
      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      final gate = repository.currentRoundGate = Completer<void>();

      repository.roomStatusController.add('active');
      await settle();
      await cubit.close();
      gate.complete();
      await settle();

      expect(repository.getGameStateCalls, loadsBefore);
      expect(states.whereType<GameLoaded>(), isEmpty);
    });

    test('closing during the state request emits nothing', () async {
      await start();
      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      final gate = repository.gameStateGate = Completer<void>();

      repository.roomStatusController.add('active');
      await settle();
      await cubit.close();
      gate.complete();
      await settle();

      expect(states.whereType<GameLoaded>(), isEmpty);
    });

    test('a game that ended is not reopened by a late answer', () async {
      await start();
      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      final gate = repository.gameStateGate = Completer<void>();

      repository.roomStatusController.add('active');
      await settle();
      repository.roomStatusController.add('finished');
      await settle();
      gate.complete();
      await settle();

      expect(cubit.state, isA<GameEnded>());
    });

    test('the host creating a round does not load it twice', () async {
      await start(viewer: 'host-player');
      final loadsBefore = repository.getGameStateCalls;
      repository.announceCreatedRound = true;

      final created = await cubit.createNewRound(
        roomId: 'room-1',
        roundNumber: 2,
      );
      await settle();

      expect(created, isTrue);
      expect(round().id, 'round-2');
      expect(repository.getGameStateCalls, loadsBefore);
      expect(repository.watchedRoundIds.where((id) => id == 'round-2'), [
        'round-2',
      ]);
    });

    test('the resubscribe after following ends in one check', () async {
      await start();
      final callsBefore = repository.currentRoundCalls;
      final loadsBefore = repository.getGameStateCalls;

      repository.serverRound = phase2Round(id: 'round-2', roundNumber: 2);
      repository.roomStatusController.add('active');
      await settle();
      await settle();

      // The event, then the replayed row of the new status subscription.
      expect(repository.currentRoundCalls, callsBefore + 2);
      expect(repository.getGameStateCalls, loadsBefore + 1);
    });
  });

  group('scores follow the players stream', () {
    test('scores are rebuilt from players, missing ones are kept', () async {
      repository.serverScores = const {
        'host-player': 0,
        'guest-player': 0,
        'left-player': 5,
      };
      await start();

      repository.playersController.add([
        _player('host-player', 10, isHost: true),
        _player('guest-player', 20),
      ]);
      await settle();

      expect(loaded().gameState.playerScores, {
        'host-player': 10,
        'guest-player': 20,
        'left-player': 5,
      });
    });

    test('a stale players event does not lower the host scores', () async {
      await start(viewer: 'host-player');
      await cubit.finalizeVoting('round-1', 'all_votes');
      expect(loaded().gameState.playerScores['host-player'], 2);

      repository.playersController.add([
        _player('host-player', 0, isHost: true),
        _player('guest-player', 0),
      ]);
      await settle();

      expect(loaded().gameState.playerScores['host-player'], 2);
    });
  });

  group('an accepted vote is confirmed from the server', () {
    final voting = phase2Round(phase: GamePhase.voting);
    final voted = voting.copyWith(
      playerVotes: const {'guest-player': 'host-player'},
      submittedVoteCount: 1,
    );

    test('the fetched vote is applied when realtime lost it', () async {
      repository.serverRound = voting;
      await start();
      repository.serverRound = voted;
      repository.currentRoundFailures.add(_networkFailure);

      await cubit.sendVote(
        roundId: 'round-1',
        voterId: 'guest-player',
        votedPlayerId: 'host-player',
      );
      await settle();

      expect(round().getPlayerVote('guest-player'), 'host-player');
      expect(round().submittedVoteCount, 1);
      expect(round().requiredVoteCount, 2);
      expect(loaded().gameState.canVote, isFalse);
    });

    test('a stale round event cannot take a shown voter tick away', () async {
      repository.serverRound = voting.copyWith(
        voterIds: {'host-player', 'guest-player'},
      );
      await start();
      expect(round().voterIds, {'host-player', 'guest-player'});

      // An older read of the same round, and one from an older server.
      repository.roundsController.add(
        voting.copyWith(voterIds: {'host-player'}),
      );
      await settle();
      expect(round().voterIds, {'host-player', 'guest-player'});
      repository.roundsController.add(voting);
      await settle();
      expect(round().voterIds, {'host-player', 'guest-player'});

      // A newer read adds a tick.
      repository.roundsController.add(
        voting.copyWith(voterIds: {'host-player', 'guest-player', 'third'}),
      );
      await settle();
      expect(round().voterIds, {'host-player', 'guest-player', 'third'});
    });

    test('a late answer after the phase changed is ignored', () async {
      repository.serverRound = voting;
      await start();
      repository.serverRound = voted;
      final gate = repository.currentRoundGate = Completer<void>();

      await cubit.sendVote(
        roundId: 'round-1',
        voterId: 'guest-player',
        votedPlayerId: 'host-player',
      );
      await settle();
      final results = phase2Round(phase: GamePhase.results);
      repository.roundsController.add(results);
      await settle();
      gate.complete();
      await settle();

      expect(round(), results);
    });
  });
}
