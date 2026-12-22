import 'package:equatable/equatable.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';

/// One shared game, as listed under "Recent games".
class FriendHistoryGame extends Equatable {
  final DateTime playedAt;

  /// Category key; may be one the app has no translation for.
  final String category;
  final int sharedRounds;

  /// True when both people took part in every finalized round of the game.
  /// Scores are only set then.
  final bool comparable;
  final int? myScore;
  final int? friendScore;

  const FriendHistoryGame({
    required this.playedAt,
    required this.category,
    required this.sharedRounds,
    required this.comparable,
    this.myScore,
    this.friendScore,
  });

  @override
  List<Object?> get props => [
    playedAt,
    category,
    sharedRounds,
    comparable,
    myScore,
    friendScore,
  ];
}

/// What the signed-in player and one friend did together online.
class FriendHistory extends Equatable {
  final FriendPerson friend;
  final int games;
  final int rounds;

  /// Games where both played every round: `aheadMe + aheadFriend + level`.
  final int comparableGames;
  final int aheadMe;
  final int aheadFriend;
  final int level;

  /// Rounds where I voted for the friend, out of [friendImposterRounds].
  final int identified;
  final int friendImposterRounds;
  final DateTime? lastPlayedAt;

  /// Newest first; never empty when [games] > 0.
  final List<FriendHistoryGame> recent;

  const FriendHistory({
    required this.friend,
    required this.games,
    required this.rounds,
    required this.comparableGames,
    required this.aheadMe,
    required this.aheadFriend,
    required this.level,
    required this.identified,
    required this.friendImposterRounds,
    required this.lastPlayedAt,
    required this.recent,
  });

  bool get isEmpty => games == 0;

  @override
  List<Object?> get props => [
    friend,
    games,
    rounds,
    comparableGames,
    aheadMe,
    aheadFriend,
    level,
    identified,
    friendImposterRounds,
    lastPlayedAt,
    recent,
  ];
}
