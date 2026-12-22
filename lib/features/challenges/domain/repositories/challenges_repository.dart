import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';

abstract class ChallengesRepository {
  /// Stores what I earned and returns the current week. Whoever calls first
  /// gets `newlyEarned`; a later call does not repeat it.
  ResultFuture<WeeklyChallenges> sync();
}
