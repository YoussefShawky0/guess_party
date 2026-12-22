import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/friends/data/models/friend_history_model.dart';

import 'friend_history_test_data.dart';

void main() {
  test('reads a full history', () {
    final history = FriendHistoryModel.fromJson(historyJson());

    expect(history.friend.userId, 'f1');
    expect(history.friend.displayName, 'Bob');
    expect(history.friend.avatarId, 'a03');
    expect(history.games, 7);
    expect(history.rounds, 24);
    expect(history.comparableGames, 6);
    expect([history.aheadMe, history.aheadFriend, history.level], [3, 2, 1]);
    expect([history.identified, history.friendImposterRounds], [3, 5]);
    expect(history.lastPlayedAt, DateTime.utc(2026, 12, 20, 18));
    expect(history.isEmpty, isFalse);

    final game = history.recent.single;
    expect(game.playedAt, DateTime.utc(2026, 12, 20, 18));
    expect(game.category, 'football_players');
    expect(game.sharedRounds, 3);
    expect(game.comparable, isTrue);
    expect([game.myScore, game.friendScore], [40, 30]);
  });

  test('reads a history without shared games', () {
    final history = FriendHistoryModel.fromJson(emptyHistoryJson());

    expect(history.isEmpty, isTrue);
    expect(history.lastPlayedAt, isNull);
    expect(history.recent, isEmpty);
    expect(history.friend.displayName, 'Bob');
  });

  test('a game that cannot be compared has no scores', () {
    final history = FriendHistoryModel.fromJson(
      historyJson(
        overrides: {
          'recent': [
            recentJson(
              overrides: {
                'comparable': false,
                'my_score': null,
                'friend_score': null,
              },
            ),
          ],
        },
      ),
    );

    final game = history.recent.single;
    expect(game.comparable, isFalse);
    expect(game.myScore, isNull);
    expect(game.friendScore, isNull);
  });

  test('accepts whole numbers that arrive as doubles', () {
    final history = FriendHistoryModel.fromJson(
      historyJson(
        overrides: {
          'games': 7.0,
          'recent': [
            recentJson(overrides: {'my_score': 40.0, 'shared_rounds': 3.0}),
          ],
        },
      ),
    );

    expect(history.games, 7);
    expect(history.recent.single.myScore, 40);
    expect(history.recent.single.sharedRounds, 3);
  });

  test('keeps the order of recent games and cannot be changed', () {
    final history = FriendHistoryModel.fromJson(
      historyJson(
        overrides: {
          'recent': [
            recentJson(overrides: {'category': 'a'}),
            recentJson(overrides: {'category': 'b'}),
          ],
        },
      ),
    );

    expect(history.recent.map((game) => game.category), ['a', 'b']);
    expect(() => history.recent.clear(), throwsUnsupportedError);
  });

  final malformed = <String, Object?>{
    'not a map': 'nope',
    'null': null,
    'missing recent': {...historyJson()}..remove('recent'),
    'recent is not a list': historyJson(overrides: {'recent': 'x'}),
    'no friend': historyJson(overrides: {'friend': null}),
    'friend without a name': historyJson(
      overrides: {
        'friend': {'user_id': 'f1', 'display_name': ' ', 'avatar_id': null},
      },
    ),
    'games is text': historyJson(overrides: {'games': '7'}),
    'games is null': historyJson(overrides: {'games': null}),
    'negative games': historyJson(overrides: {'games': -1}),
    'fractional rounds': historyJson(overrides: {'rounds': 24.5}),
    'infinite rounds': historyJson(overrides: {'rounds': double.infinity}),
    'ahead + level != comparable': historyJson(overrides: {'level': 2}),
    'comparable above games': historyJson(
      overrides: {
        'games': 5,
        'comparable_games': 6,
        'recent': [recentJson()],
      },
    ),
    'identified above impostor rounds': historyJson(
      overrides: {'identified': 6},
    ),
    'fewer rounds than games': historyJson(overrides: {'rounds': 3}),
    'games without recent': historyJson(overrides: {'recent': <Object?>[]}),
    'more recent than games': historyJson(
      overrides: {
        'games': 1,
        'rounds': 3,
        'comparable_games': 1,
        'ahead_me': 1,
        'ahead_friend': 0,
        'level': 0,
        'recent': [recentJson(), recentJson()],
      },
    ),
    'no games but a recent one': historyJson(
      overrides: {
        'games': 0,
        'rounds': 0,
        'comparable_games': 0,
        'ahead_me': 0,
        'ahead_friend': 0,
        'level': 0,
        'identified': 0,
        'friend_imposter_rounds': 0,
        'last_played_at': null,
      },
    ),
    'games without a date': historyJson(overrides: {'last_played_at': null}),
    'bad last date': historyJson(overrides: {'last_played_at': 'yesterday'}),
    'date is a number': historyJson(overrides: {'last_played_at': 5}),
    'recent row is not a map': historyJson(
      overrides: {
        'recent': ['x'],
      },
    ),
    'recent without a category': historyJson(
      overrides: {
        'recent': [
          recentJson(overrides: {'category': null}),
        ],
      },
    ),
    'recent with a bad date': historyJson(
      overrides: {
        'recent': [
          recentJson(overrides: {'played_at': 'later'}),
        ],
      },
    ),
    'recent without shared rounds': historyJson(
      overrides: {
        'recent': [
          recentJson(overrides: {'shared_rounds': 0}),
        ],
      },
    ),
    'comparable is text': historyJson(
      overrides: {
        'recent': [
          recentJson(overrides: {'comparable': 'true'}),
        ],
      },
    ),
    'comparable without scores': historyJson(
      overrides: {
        'recent': [
          recentJson(overrides: {'my_score': null}),
        ],
      },
    ),
    'comparable with a text score': historyJson(
      overrides: {
        'recent': [
          recentJson(overrides: {'friend_score': '30'}),
        ],
      },
    ),
    'not comparable with scores': historyJson(
      overrides: {
        'recent': [
          recentJson(overrides: {'comparable': false}),
        ],
      },
    ),
  };

  for (final entry in malformed.entries) {
    test('rejects malformed data: ${entry.key}', () {
      expect(
        () => FriendHistoryModel.fromJson(entry.value),
        throwsFormatException,
      );
    });
  }
}
