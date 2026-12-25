import 'dart:async';
import 'dart:math';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart'
    as entity;
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';

import '../../../helpers/game_test_fixtures.dart';
import '../presentation/cubit/game_cubit_characterization_test.dart'
    show CharacterizationGameRepository;

const _word = Character(
  id: 'zebra',
  name: 'Zebra',
  emoji: '',
  category: 'animals',
  difficulty: 'easy',
  isActive: true,
);

enum _WriteFailure { none, beforeSave, afterSave }

/// A server-side ledger. Each step creates a new authoritative snapshot.
/// Wire delivery is scheduled independently of ledger changes.
class _Ledger {
  int round = 1;
  int revision = 0;
  GamePhase phase = GamePhase.hints;
  int score = 0;
  bool guestHosts = false;
  final votes = <String, String>{};

  void finishTalking() {
    phase = GamePhase.voting;
    revision++;
  }

  void acceptVote(String voter, String suspect) {
    if (phase != GamePhase.voting || votes.containsKey(voter)) return;
    votes[voter] = suspect;
    revision++;
  }

  void results() {
    phase = GamePhase.results;
    revision++;
    score += votes['host-player'] == 'guest-player' ? 10 : 0;
  }

  void nextRound() {
    round++;
    revision = 0;
    phase = GamePhase.hints;
    votes.clear();
  }

  entity.GameState snapshot(String user, DateTime now) {
    final isGuest = user == 'guest-user';
    final showResult = phase == GamePhase.results;
    final viewer = isGuest ? 'guest-player' : 'host-player';
    return phase2GameState(
      round: phase2Round(id: 'round-$round', roundNumber: round, phase: phase)
          .copyWith(
            phaseEndTime: now.add(const Duration(minutes: 1)),
            revision: revision,
            imposterPlayerId: isGuest || showResult ? 'guest-player' : null,
            character: !isGuest || showResult ? _word : null,
            imposterRevealed: showResult,
            playerVotes: showResult
                ? Map.of(votes)
                : {if (votes.containsKey(viewer)) viewer: votes[viewer]},
            submittedVoteCount: votes.length,
          ),
    ).copyWith(
      currentPlayerId: viewer,
      playerScores: {'host-player': score, 'guest-player': 0},
      players: [
        Player(
          id: 'host-player',
          roomId: 'room-1',
          userId: 'host-user',
          username: 'Host',
          score: score,
          isHost: !guestHosts,
          isOnline: true,
        ),
        Player(
          id: 'guest-player',
          roomId: 'room-1',
          userId: 'guest-user',
          username: 'Guest',
          score: 0,
          isHost: guestHosts,
          isOnline: true,
        ),
      ],
    );
  }
}

class _World implements ServerClock {
  _World(this.random);
  final Random random;
  var now = DateTime.utc(2030);
  final trace = <String>[];
  final queue = <({DateTime due, String label, void Function() send})>[];

  @override
  Future<DateTime> getServerTime() async => now;

  void enqueue(String label, void Function() send) {
    final copies = random.nextInt(3);
    trace.add('publish $label x$copies');
    for (var i = 0; i < copies; i++) {
      queue.add((
        due: now.add(Duration(seconds: random.nextInt(5))),
        label: label,
        send: send,
      ));
    }
  }

  Future<void> tick({int seconds = 1}) async {
    now = now.add(Duration(seconds: seconds));
    queue.sort((a, b) => a.due.compareTo(b.due));
    while (queue.isNotEmpty && !queue.first.due.isAfter(now)) {
      final event = queue.removeAt(0);
      trace.add('deliver ${event.label}');
      event.send();
      await _flush();
    }
  }
}

class _Server extends CharacterizationGameRepository {
  _Server(this.ledger, this.world, this.viewer);
  final _Ledger ledger;
  final _World world;
  String viewer;
  var failWrite = _WriteFailure.none;
  Completer<entity.GameState>? blockedRead;
  Completer<RoundInfo>? blockedCreate;
  entity.GameState get snapshot => ledger.snapshot(viewer, world.now);

  @override
  Future<Either<Failure, entity.GameState>> getGameState({
    required String roomId,
    required String currentPlayerId,
  }) async {
    if (blockedRead case final gate?) return Right(await gate.future);
    return Right(ledger.snapshot(currentPlayerId, world.now));
  }

  @override
  Future<Either<Failure, RoundInfo>> getCurrentRound({
    required String roomId,
  }) async => Right(snapshot.currentRound);

  @override
  Stream<RoundInfo> watchRoundUpdates({required String roundId}) => super
      .watchRoundUpdates(roundId: roundId)
      .where((round) => round.id == roundId);

  @override
  Future<Either<Failure, RoundInfo>> createNextRound({
    required String roomId,
    required int expectedRoundNumber,
  }) async {
    ledger.nextRound();
    return Right(await blockedCreate?.future ?? snapshot.currentRound);
  }

  void publishRound() {
    final round = snapshot.currentRound;
    world.enqueue(
      '${round.id}/${round.phase.name}/${round.revision}',
      () => roundsController.add(round),
    );
  }

  @override
  Future<Either<Failure, void>> submitVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async {
    voteCalls++;
    final failure = failWrite;
    failWrite = _WriteFailure.none;
    world.trace.add('vote $voterId -> $votedPlayerId, ${failure.name}');
    if (roundId == snapshot.currentRound.id &&
        failure != _WriteFailure.beforeSave) {
      ledger.acceptVote(voterId, votedPlayerId);
      publishRound();
    }
    return failure == _WriteFailure.none
        ? const Right(null)
        : const Left(
            ServerFailure('connection lost', code: AppErrorCode.network),
          );
  }
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  const count = int.fromEnvironment('GAME_MODEL_CASES', defaultValue: 240);
  const first = int.fromEnvironment('GAME_MODEL_SEED', defaultValue: 0);
  test('online ledger converges under seeded delivery faults', () async {
    for (var seed = first; seed < first + count; seed++) {
      final random = Random(seed);
      final world = _World(random);
      final ledger = _Ledger();
      final viewer = seed.isEven ? 'host-user' : 'guest-user';
      final voter = seed.isEven ? 'host-player' : 'guest-player';
      final suspect = seed.isEven ? 'guest-player' : 'host-player';
      final server = _Server(ledger, world, viewer);
      var cubit = GameCubit(
        gameRepository: server,
        timeSyncService: TimeSyncService(world),
        loadRetryDelays: const [],
      );
      StreamSubscription<GameState>? listener;
      final observed = <GameLoaded>[];
      try {
        listener = cubit.stream.listen((state) {
          if (state is GameLoaded) observed.add(state);
        });
        await cubit.loadGameState(roomId: 'room-1', currentPlayerId: viewer);
        expect(
          cubit.serverNow.difference(world.now).inSeconds.abs(),
          lessThan(2),
        );
        await _flush();
        for (var round = 1; round <= 3; round++) {
          world.trace.add('round $round');
          server.publishRound();
          ledger.finishTalking();
          server.publishRound();
          await world.tick();
          world.trace.add('pause/resume');
          await cubit.refreshGameStateOnResume(roomId: 'room-1', maxRetries: 1);
          await _flush();

          server.failWrite = _WriteFailure.values[random.nextInt(3)];
          final answered = await cubit.sendVote(
            roundId: 'round-$round',
            voterId: voter,
            votedPlayerId: suspect,
          );
          if (!answered) {
            expect(
              await cubit.sendVote(
                roundId: 'round-$round',
                voterId: voter,
                votedPlayerId: suspect,
              ),
              isTrue,
            );
          }
          expect(ledger.votes, {voter: suspect});
          ledger.results();
          server.publishRound();

          if (round != 3) {
            ledger.nextRound();
            world.enqueue(
              'round pointer',
              () => server.roomStatusController.add('active'),
            );
          }
          if (round == 2) {
            ledger.guestHosts = true;
            final roster = server.snapshot.players;
            world.enqueue(
              'host migration',
              () => server.playersController.add(roster),
            );
          }
          await world.tick(seconds: random.nextInt(4));
        }

        await world.tick(seconds: 8);
        await cubit.refreshGameStateOnResume(roomId: 'room-1', maxRetries: 1);
        await _flush();
        final loaded = cubit.state as GameLoaded;
        expect(loaded.isReconnecting, isFalse);
        expect(loaded.gameState, server.snapshot);
        expect(server.activeRoundListeners, 1);
        expect(server.activePlayersListeners, 1);
        expect(server.activeStatusListeners, 1);

        RoundInfo? last;
        for (final state in observed) {
          final round = state.gameState.currentRound;
          if (last case final prior?) {
            expect(round.roundNumber, greaterThanOrEqualTo(prior.roundNumber));
            if (round.id == prior.id) {
              expect(
                round.phase.index,
                greaterThanOrEqualTo(prior.phase.index),
              );
              expect(round.revision!, greaterThanOrEqualTo(prior.revision!));
            }
          }
          if (round.phase != GamePhase.results) {
            if (viewer == 'guest-user') {
              expect(round.character, isNull);
            } else {
              expect(round.imposterPlayerId, isNull);
            }
          }
          last = round;
        }

        if (random.nextBool()) {
          world.trace.add('host creates round 4, answer held');
          final created = server.blockedCreate = Completer<RoundInfo>();
          final creating = cubit.createNewRound(
            roomId: 'room-1',
            roundNumber: 4,
          );
          final staleCreated = server.snapshot.currentRound;
          ledger.finishTalking();
          ledger.results();
          ledger.nextRound();
          world.trace.add('server already at round 5 on resume');
          await cubit.refreshGameStateOnResume(roomId: 'room-1', maxRetries: 1);
          expect(
            (cubit.state as GameLoaded).gameState.currentRound.roundNumber,
            5,
          );
          created.complete(staleCreated);
          await creating;
          expect(
            (cubit.state as GameLoaded).gameState.currentRound.roundNumber,
            5,
          );
          expect(server.regressionWatchedRoundIds.last, 'round-5');
        }

        world.trace.add('close during resume');
        final gate = server.blockedRead = Completer<entity.GameState>();
        final inFlight = cubit.refreshGameStateOnResume(roomId: 'room-1');
        await cubit.close();
        final emissions = observed.length;
        gate.complete(server.snapshot);
        await inFlight;
        expect(observed.length, emissions);
        expect(server.activeRoundListeners, 0);
        expect(server.activePlayersListeners, 0);
        expect(server.activeStatusListeners, 0);
        server.blockedRead = null;

        world.trace.add('return after close');
        cubit = GameCubit(
          gameRepository: server,
          timeSyncService: TimeSyncService(world),
          loadRetryDelays: const [],
        );
        await cubit.loadGameState(roomId: 'room-1', currentPlayerId: viewer);
        expect((cubit.state as GameLoaded).gameState, server.snapshot);
      } catch (error, stack) {
        Error.throwWithStackTrace(
          StateError('seed=$seed\n${world.trace.join('\n')}\n$error'),
          stack,
        );
      } finally {
        await listener?.cancel();
        await cubit.close();
        await server.dispose();
      }
    }
  });
}
