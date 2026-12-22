/// A valid `get_friend_history` payload; [overrides] replace top-level keys.
Map<String, Object?> historyJson({Map<String, Object?> overrides = const {}}) =>
    {
      'friend': {'user_id': 'f1', 'display_name': 'Bob', 'avatar_id': 'a03'},
      'games': 7,
      'rounds': 24,
      'comparable_games': 6,
      'ahead_me': 3,
      'ahead_friend': 2,
      'level': 1,
      'identified': 3,
      'friend_imposter_rounds': 5,
      'last_played_at': '2026-12-20T18:00:00+00:00',
      'recent': [recentJson()],
      ...overrides,
    };

Map<String, Object?> recentJson({Map<String, Object?> overrides = const {}}) =>
    {
      'played_at': '2026-12-20T18:00:00+00:00',
      'category': 'football_players',
      'shared_rounds': 3,
      'comparable': true,
      'my_score': 40,
      'friend_score': 30,
      ...overrides,
    };

Map<String, Object?> emptyHistoryJson() => historyJson(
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
    'recent': <Object?>[],
  },
);
