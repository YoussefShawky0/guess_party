import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/presentation/cubit/round_progress.dart';

import '../../../../helpers/game_test_fixtures.dart';

void main() {
  group('isRoundAhead', () {
    test('a later round with another id is ahead', () {
      expect(
        isRoundAhead(phase2Round(id: 'round-2', roundNumber: 2), phase2Round()),
        isTrue,
      );
    });

    test('the same round is not ahead', () {
      expect(isRoundAhead(phase2Round(), phase2Round()), isFalse);
    });

    test('an earlier round is not ahead', () {
      expect(
        isRoundAhead(
          phase2Round(id: 'round-1', roundNumber: 1),
          phase2Round(id: 'round-2', roundNumber: 2),
        ),
        isFalse,
      );
    });

    test('a different id with the same number is not ahead', () {
      expect(isRoundAhead(phase2Round(id: 'other'), phase2Round()), isFalse);
    });
  });

  group('higherScores', () {
    test('keeps the higher value per player', () {
      expect(higherScores({'a': 20, 'b': 0}, {'a': 10, 'b': 10}), {
        'a': 20,
        'b': 10,
      });
    });

    test('keeps players missing from the incoming scores', () {
      expect(higherScores({'a': 10, 'b': 20}, {'a': 30}), {'a': 30, 'b': 20});
    });

    test('adds players only the incoming scores know', () {
      expect(higherScores({'a': 10}, {'c': 5}), {'a': 10, 'c': 5});
    });
  });

  group('connectedPlayersForRound', () {
    Player player(String id, {required bool online}) => Player(
      id: id,
      roomId: 'room-1',
      userId: '$id-user',
      username: id,
      score: 0,
      isHost: false,
      isOnline: online,
    );

    test('counts online players of the round', () {
      final game = phase2GameState();
      expect(connectedPlayersForRound(game: game, roundId: 'round-1'), 2);
    });

    test('ignores offline players', () {
      final game = phase2GameState().copyWith(
        players: [
          player('host-player', online: true),
          player('guest-player', online: false),
        ],
      );
      expect(connectedPlayersForRound(game: game, roundId: 'round-1'), 1);
    });

    test('ignores online players who are not in the round', () {
      final game = phase2GameState().copyWith(
        players: [
          player('host-player', online: true),
          player('guest-player', online: true),
          player('late-player', online: true),
        ],
      );
      expect(connectedPlayersForRound(game: game, roundId: 'round-1'), 2);
    });

    test('counts every online player for another round id', () {
      final game = phase2GameState().copyWith(
        players: [
          player('host-player', online: true),
          player('late-player', online: true),
        ],
      );
      expect(connectedPlayersForRound(game: game, roundId: 'round-9'), 2);
    });
  });
}
