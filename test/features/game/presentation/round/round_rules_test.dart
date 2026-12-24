import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/round_rules.dart';

import '../../../../helpers/game_test_fixtures.dart';

Player _player(String id) => Player(
  id: id,
  roomId: 'room-1',
  userId: 'user-$id',
  username: id,
  score: 0,
  isHost: id == 'a',
  isOnline: true,
);

void main() {
  final players = [for (final id in 'abcd'.split('')) _player(id)];

  RoundInfo round(Map<String, String?> votes) =>
      phase2Round().copyWith(imposterPlayerId: 'd', playerVotes: votes);

  String order(int number) =>
      speakingOrder(players, number).map((p) => p.id).join();

  test('the starter moves one seat each round and wraps', () {
    expect(order(1), 'abcd');
    expect(order(2), 'bcda');
    expect(order(5), 'abcd');
    expect(speakingOrder(const [], 3), isEmpty);
  });

  test('the turn is the first player without a recorded vote', () {
    expect(currentVoter(players, round(const {}))?.id, 'a');
    expect(currentVoter(players, round(const {'a': 'd', 'c': 'd'}))?.id, 'b');
    expect(
      currentVoter(
        players,
        round(const {'a': 'd', 'b': 'd', 'c': 'd', 'd': 'a'}),
      ),
      isNull,
    );
  });

  test('caught: correct votes pay, the imposter gets nothing', () {
    expect(roundGains(players, round(const {'a': 'd', 'b': 'd', 'c': 'a'})), {
      'a': 10,
      'b': 10,
      'c': 0,
      'd': 0,
    });
  });

  test('a tie lets the imposter escape, and the correct vote still pays', () {
    expect(roundGains(players, round(const {'a': 'd', 'd': 'a'})), {
      'a': 10,
      'b': 0,
      'c': 0,
      'd': 20,
    });
  });

  test('nobody voted: the imposter escapes', () {
    expect(roundGains(players, round(const {}))['d'], 20);
  });

  test('no gains while the imposter is still secret', () {
    expect(
      roundGains(players, round(const {}).copyWith(imposterPlayerId: null)),
      isEmpty,
    );
  });
}
