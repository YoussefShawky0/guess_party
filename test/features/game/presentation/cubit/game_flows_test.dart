import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart'
    as entity;
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_ending.dart';
import 'package:guess_party/features/game/presentation/cubit/game_loader.dart';
import 'package:guess_party/features/game/presentation/cubit/game_retry_scheduler.dart';
import 'package:guess_party/features/game/presentation/cubit/game_state.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';
import 'package:guess_party/features/game/presentation/cubit/game_voting.dart';

import '../../../../helpers/game_test_fixtures.dart';
import 'game_cubit_characterization_test.dart' show FixedServerClock;

void main() {
  final tracker = GameTracker(const NoopAnalyticsService());
  late _Repository repository;
  late GameRetryScheduler scheduler;

  setUp(() {
    repository = _Repository();
    scheduler = GameRetryScheduler();
    addTearDown(scheduler.dispose);
  });

  test('GameEnding discards final scores from a superseded session', () async {
    final oldScores = Completer<Either<Failure, List<Player>>>();
    final newScores = Completer<Either<Failure, List<Player>>>();
    repository.scoreReads.addAll([oldScores.future, newScores.future]);
    final ended = <GameEnded>[];
    var session = 1;
    final ending = GameEnding(
      repository,
      tracker: tracker,
      finalScoresTimeout: const Duration(seconds: 3),
      readState: () => GameLoaded(phase2GameState()),
      readSession: () => session,
      isClosed: () => false,
      onEnded: ended.add,
      onActionFailure: (code) => fail('Unexpected failure: $code'),
    );

    final oldEnd = ending.complete('old-room');
    session++;
    final newEnd = ending.complete('new-room');

    oldScores.complete(const Right(phase2Players));
    await oldEnd;
    expect(ended, isEmpty);

    newScores.complete(const Right(phase2Players));
    await newEnd;
    expect(ended.single.players, phase2Players);
  });

  test(
    'GameLoader only applies the latest resume in the same session',
    () async {
      final firstSnapshot = Completer<Either<Failure, entity.GameState>>();
      final latestSnapshot = Completer<Either<Failure, entity.GameState>>();
      repository.snapshots.addAll([
        firstSnapshot.future,
        latestSnapshot.future,
      ]);
      final subscriptions = <String>[];
      var current = GameLoaded(phase2GameState());
      final loader = GameLoader(
        repository,
        timeSyncService: TimeSyncService(FixedServerClock()),
        tracker: tracker,
        retryScheduler: scheduler,
        retryDelays: const [],
        readState: () => current,
        readSession: () => 1,
        isClosed: () => false,
        beginLoad: (_, _) => fail('Unexpected initial load'),
        onLoaded: (loaded) => current = loaded,
        onLoadError: (code) => fail('Unexpected failure: $code'),
        subscribe: (roundId, {required roomId}) => subscriptions.add(roundId!),
        onUnavailable: (_, _) async => fail('Unexpected unavailable round'),
      );
      Future<void> resume() => loader.refreshSnapshot(
        roomId: 'room-1',
        sessionRoomId: 'room-1',
        currentPlayerId: 'guest-user',
        maxRetries: 1,
        reconnectOnResume: true,
      );

      final first = resume();
      final latest = resume();
      latestSnapshot.complete(Right(phase2GameState()));
      await latest;
      final applied = current;

      firstSnapshot.complete(
        Right(phase2GameState().copyWith(playerScores: {'host-player': 50})),
      );
      await first;

      expect(current, same(applied));
      expect(current.isReconnecting, isFalse);
      expect(subscriptions, ['round-1']);
    },
  );

  test('GameVoting confirms only the submitting voter’s choice', () async {
    final votingRound = phase2Round(phase: GamePhase.voting);
    final shown = GameLoaded(
      phase2GameState().copyWith(currentRound: votingRound),
      isReconnecting: true,
    );
    repository.confirmedRound = votingRound.copyWith(
      playerVotes: const {
        'guest-player': 'host-player',
        'host-player': 'guest-player',
      },
      submittedVoteCount: 2,
      requiredVoteCount: 2,
      voterIds: const {'guest-player', 'host-player'},
    );
    final confirmed = Completer<GameLoaded>();
    final voting = GameVoting(
      repository,
      tracker: tracker,
      retryScheduler: scheduler,
      retryDelays: const [],
      readState: () => shown,
      readSession: () => 1,
      isClosed: () => false,
      isClosing: () => false,
      onLoaded: confirmed.complete,
      onInlineFailure: (_, code) => fail('Unexpected failure: $code'),
      onActionFailure: (code) => fail('Unexpected failure: $code'),
      onVoteAccepted: () {},
    );

    expect(
      await voting.sendVote(
        roundId: votingRound.id,
        voterId: 'guest-player',
        votedPlayerId: 'host-player',
      ),
      isTrue,
    );
    final loaded = await confirmed.future;
    final round = loaded.gameState.currentRound;
    expect(round.playerVotes, {'guest-player': 'host-player'});
    expect(round.voterIds, {'guest-player', 'host-player'});
    expect(round.submittedVoteCount, 2);
    expect(round.requiredVoteCount, 2);
    expect(loaded.isReconnecting, isTrue);
  });
}

class _Repository implements GameRepository {
  final snapshots = <Future<Either<Failure, entity.GameState>>>[];
  final scoreReads = <Future<Either<Failure, List<Player>>>>[];
  late RoundInfo confirmedRound;

  @override
  Future<Either<Failure, entity.GameState>> getGameState({
    required String roomId,
    required String currentPlayerId,
  }) => snapshots.removeAt(0);

  @override
  Future<Either<Failure, List<Player>>> getRoomPlayers({
    required String roomId,
  }) => scoreReads.removeAt(0);

  @override
  Future<Either<Failure, RoundInfo>> getCurrentRound({
    required String roomId,
  }) async => Right(confirmedRound);

  @override
  Future<Either<Failure, void>> submitVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async => const Right(null);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
