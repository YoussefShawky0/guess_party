import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_snapshot_merger.dart';

void main() {
  const merger = GameSnapshotMerger();
  final round = RoundInfo(
    id: 'round-1',
    roomId: 'room',
    roundNumber: 1,
    phase: GamePhase.voting,
    phaseEndTime: DateTime.utc(2026),
    imposterPlayerId: null,
    character: null,
    imposterRevealed: false,
    playerIds: const ['a', 'b'],
    playerHints: const {},
    playerVotes: const {},
  );
  const player = Player(
    id: 'a',
    roomId: 'room',
    userId: 'user-a',
    username: 'A',
    score: 10,
    isHost: true,
  );
  final game = GameState(
    roomId: 'room',
    currentRound: round.copyWith(revision: 2, voterIds: {'a'}),
    players: const [player],
    currentPlayerId: 'a',
    totalRounds: 3,
    roundDuration: 60,
    playerScores: const {'a': 20, 'b': 10},
    gameMode: 'online',
  );

  GameState? resume(GameState refreshed, {GameState? before}) => merger
      .mergeResume(current: game, before: before ?? game, refreshed: refreshed);

  test('applies a newer revision and keeps known voters', () {
    final incoming = round.copyWith(revision: 3, voterIds: {'b'});
    final expected = incoming.copyWith(voterIds: {'a', 'b'});
    expect(merger.mergeRound(game, incoming)?.currentRound, expected);
    expect(
      resume(game.copyWith(currentRound: incoming))?.currentRound,
      expected,
    );
  });

  test('a stale round leaves the shown round while refreshing the roster', () {
    final stale = round.copyWith(revision: 1);
    final refreshed = game.copyWith(currentRound: stale, players: []);
    expect(merger.mergeRound(game, stale), isNull);
    expect(
      resume(refreshed),
      refreshed.copyWith(currentRound: game.currentRound),
    );
  });

  test('a same-round answer with no revision keeps shown progress', () {
    final incoming = round.copyWith(submittedVoteCount: 2);
    final expected = incoming.copyWith(revision: 2, voterIds: {'a'});
    expect(merger.mergeRound(game, incoming)?.currentRound, expected);
    expect(
      resume(game.copyWith(currentRound: incoming))?.currentRound,
      expected,
    );
  });

  test(
    'a changed round during the read requires a newer revision or phase',
    () {
      final before = game.copyWith(currentRound: round.copyWith(revision: 1));
      final sameRevision = round.copyWith(revision: 2, submittedVoteCount: 2);

      RoundInfo? apply(RoundInfo incoming) => resume(
        game.copyWith(currentRound: incoming),
        before: before,
      )?.currentRound;

      expect(apply(sameRevision), game.currentRound);
      expect(apply(sameRevision.copyWith(revision: 3))?.revision, 3);
      expect(
        apply(sameRevision.copyWith(phase: GamePhase.results))?.phase,
        GamePhase.results,
      );
    },
  );

  test('resume adopts a round ahead without carrying voters forward', () {
    final next = round.copyWith(id: 'round-2', roundNumber: 2);
    expect(resume(game.copyWith(currentRound: next))?.currentRound, next);
    expect(merger.mergeRound(game, next), isNull);
  });

  test('resume keeps a roster that changed during the read', () {
    final before = game.copyWith(players: []);
    expect(resume(before, before: before)?.players, same(game.players));
  });

  test(
    'both roster paths keep higher scores and scores for missing players',
    () {
      final refreshed = game.copyWith(playerScores: {'a': 10, 'c': 30});
      expect(resume(refreshed)?.playerScores, {'a': 20, 'b': 10, 'c': 30});

      final players = [player];
      final fromStream = merger.mergePlayers(game, players);
      expect(fromStream.players, same(players));
      expect(fromStream.playerScores, game.playerScores);
    },
  );

  test('ignores a resume snapshot or round from another room', () {
    expect(resume(game.copyWith(roomId: 'other-room')), isNull);
    expect(
      merger.mergeRound(game, round.copyWith(roomId: 'other-room')),
      isNull,
    );
  });
}
