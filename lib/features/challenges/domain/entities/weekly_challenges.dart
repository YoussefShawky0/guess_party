import 'package:equatable/equatable.dart';

/// The challenges this app version knows. The server may send others; they
/// are skipped (see `WeeklyChallengesModel`).
enum ChallengeKey {
  playRounds('play_rounds'),
  playGames('play_games'),
  playCategories('play_categories'),
  spotImpostor('spot_impostor'),
  scorePoints('score_points'),
  gamesWithFriend('games_with_friend'),
  differentPlayers('different_players'),
  differentFriends('different_friends');

  const ChallengeKey(this.wireName);

  /// The name used by the server and by analytics.
  final String wireName;

  static ChallengeKey? fromWireName(Object? name) {
    for (final key in values) {
      if (key.wireName == name) return key;
    }
    return null;
  }
}

class WeeklyChallenge extends Equatable {
  final ChallengeKey key;

  /// Never above [target]; equal to it when [earned].
  final int progress;
  final int target;
  final bool earned;

  const WeeklyChallenge({
    required this.key,
    required this.progress,
    required this.target,
    required this.earned,
  });

  /// 0..1, for the progress bar.
  double get fraction => target <= 0 ? 0 : (progress / target).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [key, progress, target, earned];
}

enum TimeLeftUnit { days, hours, lessThanHour }

/// What to say about the time left: days when at least one full day remains,
/// else hours, else "less than an hour".
class TimeLeft extends Equatable {
  final TimeLeftUnit unit;

  /// 0 for [TimeLeftUnit.lessThanHour].
  final int count;

  const TimeLeft._(this.unit, this.count);

  factory TimeLeft.of(Duration left) {
    if (left.inDays >= 1) return TimeLeft._(TimeLeftUnit.days, left.inDays);
    if (left.inHours >= 1) return TimeLeft._(TimeLeftUnit.hours, left.inHours);
    return const TimeLeft._(TimeLeftUnit.lessThanHour, 0);
  }

  @override
  List<Object?> get props => [unit, count];
}

/// The current week of challenges, as `sync_my_weekly_challenges` reports it.
class WeeklyChallenges extends Equatable {
  /// `yyyy-MM-dd`, the Saturday the week started on. Part of the identity of
  /// an announcement, never shown.
  final String weekStart;

  /// Time left when the data arrived. The phone does not tick it down.
  final Duration endsIn;

  /// Weeks in a row with 2 or more earned.
  final int streak;

  /// Earned this week, as the server counts them (also challenges this app
  /// does not know).
  final int earnedCount;

  /// How many challenges the week has, including ones this app does not know.
  final int total;

  /// Only the challenges this app knows, in the server's order.
  final List<WeeklyChallenge> challenges;

  /// Known challenges this very call stored: announce each exactly once.
  final List<ChallengeKey> newlyEarned;

  const WeeklyChallenges({
    required this.weekStart,
    required this.endsIn,
    required this.streak,
    required this.earnedCount,
    required this.total,
    required this.challenges,
    required this.newlyEarned,
  });

  TimeLeft get timeLeft => TimeLeft.of(endsIn);

  /// Everything done.
  bool get isPerfect => total > 0 && earnedCount >= total;

  /// Two of three keep the streak.
  bool get keepsStreak => earnedCount >= 2;

  WeeklyChallenge? challenge(ChallengeKey key) {
    for (final challenge in challenges) {
      if (challenge.key == key) return challenge;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    weekStart,
    endsIn,
    streak,
    earnedCount,
    total,
    challenges,
    newlyEarned,
  ];
}
