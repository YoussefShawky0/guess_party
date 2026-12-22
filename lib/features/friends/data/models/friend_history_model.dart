import 'package:guess_party/features/friends/data/models/friend_person_model.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';

class FriendHistoryGameModel extends FriendHistoryGame {
  const FriendHistoryGameModel._({
    required super.playedAt,
    required super.category,
    required super.sharedRounds,
    required super.comparable,
    super.myScore,
    super.friendScore,
  });

  factory FriendHistoryGameModel.fromJson(Object? json) {
    if (json is Map) {
      final category = json['category'];
      final comparable = json['comparable'];
      final rounds = _count(json['shared_rounds']);
      final date = _date(json['played_at']);
      final mine = _score(json['my_score']);
      final theirs = _score(json['friend_score']);
      // Scores exist exactly when the game can be compared.
      final scoresMatch = comparable == true
          ? mine != null && theirs != null
          : json['my_score'] == null && json['friend_score'] == null;
      if (category is String &&
          comparable is bool &&
          rounds != null &&
          rounds > 0 &&
          date != null &&
          scoresMatch) {
        return FriendHistoryGameModel._(
          playedAt: date,
          category: category,
          sharedRounds: rounds,
          comparable: comparable,
          myScore: mine,
          friendScore: theirs,
        );
      }
    }
    throw const FormatException('Invalid friend history game');
  }
}

class FriendHistoryModel extends FriendHistory {
  const FriendHistoryModel._({
    required super.friend,
    required super.games,
    required super.rounds,
    required super.comparableGames,
    required super.aheadMe,
    required super.aheadFriend,
    required super.level,
    required super.identified,
    required super.friendImposterRounds,
    required super.lastPlayedAt,
    required super.recent,
  });

  /// Anything that does not add up is rejected here, so the screen can rely
  /// on the numbers.
  factory FriendHistoryModel.fromJson(Object? json) {
    if (json is Map && json['recent'] is List) {
      final games = _count(json['games']);
      final rounds = _count(json['rounds']);
      final comparableGames = _count(json['comparable_games']);
      final aheadMe = _count(json['ahead_me']);
      final aheadFriend = _count(json['ahead_friend']);
      final level = _count(json['level']);
      final identified = _count(json['identified']);
      final friendImposterRounds = _count(json['friend_imposter_rounds']);
      final rawDate = json['last_played_at'];
      final lastPlayedAt = rawDate == null ? null : _date(rawDate);
      final recent = [
        for (final row in json['recent'] as List)
          FriendHistoryGameModel.fromJson(row),
      ];

      if (games != null &&
          rounds != null &&
          comparableGames != null &&
          aheadMe != null &&
          aheadFriend != null &&
          level != null &&
          identified != null &&
          friendImposterRounds != null &&
          aheadMe + aheadFriend + level == comparableGames &&
          comparableGames <= games &&
          identified <= friendImposterRounds &&
          (rawDate == null) == (lastPlayedAt == null) &&
          (games == 0
              ? lastPlayedAt == null && recent.isEmpty
              : lastPlayedAt != null &&
                    rounds >= games &&
                    recent.isNotEmpty &&
                    recent.length <= games)) {
        return FriendHistoryModel._(
          friend: FriendPersonModel.fromJson(json['friend']),
          games: games,
          rounds: rounds,
          comparableGames: comparableGames,
          aheadMe: aheadMe,
          aheadFriend: aheadFriend,
          level: level,
          identified: identified,
          friendImposterRounds: friendImposterRounds,
          lastPlayedAt: lastPlayedAt,
          recent: List.unmodifiable(recent),
        );
      }
    }
    throw const FormatException('Invalid friend history');
  }
}

/// A whole number >= 0, whether it arrived as an int or as 3.0.
int? _count(Object? value) {
  if (value is! num || !value.isFinite || value != value.truncate()) {
    return null;
  }
  final whole = value.toInt();
  return whole < 0 ? null : whole;
}

int? _score(Object? value) {
  if (value is! num || !value.isFinite || value != value.truncate()) {
    return null;
  }
  return value.toInt();
}

DateTime? _date(Object? value) =>
    value is String ? DateTime.tryParse(value) : null;
