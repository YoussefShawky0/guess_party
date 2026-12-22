import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';

class WeeklyChallengesModel extends WeeklyChallenges {
  const WeeklyChallengesModel._({
    required super.weekStart,
    required super.endsIn,
    required super.streak,
    required super.earnedCount,
    required super.total,
    required super.challenges,
    required super.newlyEarned,
  });

  /// Structure that does not add up is rejected; a challenge this app does
  /// not know is skipped, but still counts in [total] and `earned_count`, so
  /// "1 of 3" stays true on an old app.
  factory WeeklyChallengesModel.fromJson(Object? json) {
    if (json is Map &&
        json['challenges'] is List &&
        json['newly_earned'] is List) {
      final weekStart = json['week_start'];
      final seconds = _count(json['ends_in_seconds']);
      final streak = _count(json['streak']);
      final earnedCount = _count(json['earned_count']);

      final rawChallenges = json['challenges'] as List;
      final known = <WeeklyChallenge>[];
      for (final raw in rawChallenges) {
        final challenge = _challenge(raw);
        if (challenge != null) known.add(challenge);
      }
      final keys = {for (final challenge in known) challenge.key};

      final newlyEarned = <ChallengeKey>[];
      for (final raw in json['newly_earned'] as List) {
        if (raw is! String) throw const FormatException('Invalid newly_earned');
        final key = ChallengeKey.fromWireName(raw);
        // Unknown keys cannot be shown; a key the list does not show as
        // earned would contradict itself.
        if (key != null &&
            !newlyEarned.contains(key) &&
            known.any((c) => c.key == key && c.earned)) {
          newlyEarned.add(key);
        }
      }

      if (weekStart is String &&
          _isDate(weekStart) &&
          seconds != null &&
          streak != null &&
          earnedCount != null &&
          keys.length == known.length &&
          earnedCount <= rawChallenges.length &&
          earnedCount >= known.where((c) => c.earned).length) {
        return WeeklyChallengesModel._(
          weekStart: weekStart,
          endsIn: Duration(seconds: seconds),
          streak: streak,
          earnedCount: earnedCount,
          total: rawChallenges.length,
          challenges: List.unmodifiable(known),
          newlyEarned: List.unmodifiable(newlyEarned),
        );
      }
    }
    throw const FormatException('Invalid weekly challenges');
  }
}

/// Null for a key this app does not know. Anything else that is wrong throws.
WeeklyChallenge? _challenge(Object? raw) {
  if (raw is! Map) throw const FormatException('Invalid challenge');
  final name = raw['key'];
  if (name is! String) throw const FormatException('Invalid challenge key');
  final key = ChallengeKey.fromWireName(name);
  if (key == null) return null;

  final progress = _count(raw['progress']);
  final target = _count(raw['target']);
  final earned = raw['earned'];
  if (progress == null || target == null || target < 1 || earned is! bool) {
    throw const FormatException('Invalid challenge');
  }
  return WeeklyChallenge(
    key: key,
    // Capped at the target, and an earned challenge always shows as full.
    progress: earned || progress > target ? target : progress,
    target: target,
    earned: earned,
  );
}

/// `yyyy-MM-dd` of a real day ("2026-13-45" rolls over, so compare back).
bool _isDate(String value) {
  if (!RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)) return false;
  final date = DateTime.utc(
    int.parse(value.substring(0, 4)),
    int.parse(value.substring(5, 7)),
    int.parse(value.substring(8, 10)),
  );
  return date.toIso8601String().startsWith(value);
}

/// A whole number >= 0, whether it arrived as an int or as 3.0.
int? _count(Object? value) {
  if (value is! num || !value.isFinite || value != value.truncate()) {
    return null;
  }
  final whole = value.toInt();
  return whole < 0 ? null : whole;
}
