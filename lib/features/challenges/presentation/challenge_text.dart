import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// The goal with its target, for example "Spot the impostor 2 times".
String challengeTitle(AppLocalizations l10n, ChallengeKey key, int target) =>
    switch (key) {
      ChallengeKey.playRounds => l10n.challengePlayRounds(target),
      ChallengeKey.playGames => l10n.challengePlayGames(target),
      ChallengeKey.playCategories => l10n.challengePlayCategories(target),
      ChallengeKey.spotImpostor => l10n.challengeSpotImpostor(target),
      ChallengeKey.scorePoints => l10n.challengeScorePoints(target),
      ChallengeKey.gamesWithFriend => l10n.challengeGamesWithFriend(target),
      ChallengeKey.differentPlayers => l10n.challengeDifferentPlayers(target),
      ChallengeKey.differentFriends => l10n.challengeDifferentFriends(target),
    };

/// "2 days left", "5 hours left" or "Less than an hour left".
String timeLeftText(AppLocalizations l10n, TimeLeft left) =>
    switch (left.unit) {
      TimeLeftUnit.days => l10n.challengesTimeLeftDays(left.count),
      TimeLeftUnit.hours => l10n.challengesTimeLeftHours(left.count),
      TimeLeftUnit.lessThanHour => l10n.challengesTimeLeftLessThanHour,
    };
