import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';

/// The one thing Home shows under its buttons.
sealed class HomeNow {
  const HomeNow();
}

final class NowInvite extends HomeNow {
  const NowInvite(this.invite);

  final FriendRoomInvite invite;
}

final class NowCup extends HomeNow {
  const NowCup(this.cup);

  final CupSummary cup;
}

final class NowChallenge extends HomeNow {
  const NowChallenge(this.challenge, this.timeLeft);

  final WeeklyChallenge challenge;
  final TimeLeft timeLeft;
}

/// A cup this close to its end is worth a word.
const homeNowCupWindow = Duration(hours: 48);

/// Picks what Home shows, in this order of weight:
///
/// 1. a friend's invite (someone is waiting for me right now),
/// 2. the running cup that ends first, when it ends within 48 hours and I
///    have a place in it,
/// 3. the unearned challenge that is the closest to done, from half way on,
/// 4. nothing. A new player with no progress sees nothing.
///
/// Only true facts: no card without a real place, count or deadline.
HomeNow? pickHomeNow({
  required List<FriendRoomInvite> invites,
  MyCups? cups,
  WeeklyChallenges? challenges,
}) {
  for (final invite in invites) {
    if (invite.expiresIn > Duration.zero) return NowInvite(invite);
  }

  CupSummary? soonest;
  for (final cup in cups?.running ?? const <CupSummary>[]) {
    final usable =
        cup.endsIn > Duration.zero &&
        cup.endsIn <= homeNowCupWindow &&
        cup.games > 0 &&
        cup.place != null;
    if (usable && (soonest == null || cup.endsIn < soonest.endsIn)) {
      soonest = cup;
    }
  }
  if (soonest != null) return NowCup(soonest);

  WeeklyChallenge? closest;
  for (final challenge in challenges?.challenges ?? const []) {
    final usable =
        !challenge.earned && challenge.progress > 0 && challenge.fraction >= .5;
    // Strictly greater: on a tie the first in the list stays.
    if (usable && (closest == null || challenge.fraction > closest.fraction)) {
      closest = challenge;
    }
  }
  if (closest != null) return NowChallenge(closest, challenges!.timeLeft);

  return null;
}
