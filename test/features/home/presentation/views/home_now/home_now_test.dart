import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/home_now.dart';

FriendRoomInvite invite(String id, {Duration? expiresIn}) => FriendRoomInvite(
  id: id,
  roomId: 'room-$id',
  inviter: FriendPerson(userId: 'u-$id', displayName: 'Sara'),
  expiresIn: expiresIn ?? const Duration(minutes: 20),
);

CupSummary cup(
  String id, {
  Duration endsIn = const Duration(hours: 5),
  int games = 3,
  int? place = 2,
}) => CupSummary(
  id: id,
  name: 'Cup $id',
  endsIn: endsIn,
  members: 4,
  games: games,
  place: place,
  champion: false,
);

MyCups cups(List<CupSummary> running) =>
    MyCups(running: running, finished: const []);

WeeklyChallenge challenge(
  ChallengeKey key,
  int progress,
  int target, {
  bool earned = false,
}) => WeeklyChallenge(
  key: key,
  progress: progress,
  target: target,
  earned: earned,
);

WeeklyChallenges week(List<WeeklyChallenge> list) => WeeklyChallenges(
  weekStart: '2026-12-19',
  endsIn: const Duration(days: 2, hours: 3),
  streak: 0,
  earnedCount: 0,
  total: list.length,
  challenges: list,
  newlyEarned: const [],
);

void main() {
  group('pickHomeNow', () {
    test('nothing at all gives null', () {
      expect(pickHomeNow(invites: const []), isNull);
      expect(
        pickHomeNow(
          invites: const [],
          cups: cups(const []),
          challenges: week(const []),
        ),
        isNull,
      );
    });

    test('a new player with no progress gets null', () {
      final result = pickHomeNow(
        invites: const [],
        cups: cups([cup('a', games: 0, place: null)]),
        challenges: week([
          challenge(ChallengeKey.playGames, 0, 3),
          challenge(ChallengeKey.playRounds, 0, 5),
        ]),
      );
      expect(result, isNull);
    });

    group('invites', () {
      test('the first usable invite wins over a cup and a challenge', () {
        final result = pickHomeNow(
          invites: [invite('a'), invite('b')],
          cups: cups([cup('c')]),
          challenges: week([challenge(ChallengeKey.playGames, 2, 3)]),
        );
        expect(result, isA<NowInvite>());
        expect((result! as NowInvite).invite.id, 'a');
      });

      test('an invite with no time left is skipped', () {
        final result = pickHomeNow(
          invites: [
            invite('a', expiresIn: Duration.zero),
            invite('b'),
          ],
        );
        expect((result! as NowInvite).invite.id, 'b');
      });

      test('only expired invites fall through to the cup', () {
        final result = pickHomeNow(
          invites: [invite('a', expiresIn: Duration.zero)],
          cups: cups([cup('c')]),
        );
        expect(result, isA<NowCup>());
      });
    });

    group('cups', () {
      test('exactly 48 hours is still usable', () {
        final result = pickHomeNow(
          invites: const [],
          cups: cups([cup('a', endsIn: const Duration(hours: 48))]),
        );
        expect(result, isA<NowCup>());
      });

      test('one second above 48 hours is not', () {
        final result = pickHomeNow(
          invites: const [],
          cups: cups([cup('a', endsIn: const Duration(hours: 48, seconds: 1))]),
        );
        expect(result, isNull);
      });

      test('zero time left (finished or over) is not usable', () {
        expect(
          pickHomeNow(
            invites: const [],
            cups: cups([cup('a', endsIn: Duration.zero)]),
          ),
          isNull,
        );
      });

      test('one second left is usable', () {
        expect(
          pickHomeNow(
            invites: const [],
            cups: cups([cup('a', endsIn: const Duration(seconds: 1))]),
          ),
          isA<NowCup>(),
        );
      });

      test('no games is not usable', () {
        expect(
          pickHomeNow(invites: const [], cups: cups([cup('a', games: 0)])),
          isNull,
        );
      });

      test('no place is not usable', () {
        expect(
          pickHomeNow(invites: const [], cups: cups([cup('a', place: null)])),
          isNull,
        );
      });

      test('the cup that ends first wins, whatever the list order', () {
        final result = pickHomeNow(
          invites: const [],
          cups: cups([
            cup('late', endsIn: const Duration(hours: 40)),
            cup('soon', endsIn: const Duration(hours: 3)),
          ]),
        );
        expect((result! as NowCup).cup.id, 'soon');
      });

      test('an unusable cup that ends first does not hide a usable one', () {
        final result = pickHomeNow(
          invites: const [],
          cups: cups([
            cup('empty', endsIn: const Duration(hours: 1), games: 0),
            cup('ok', endsIn: const Duration(hours: 30)),
          ]),
        );
        expect((result! as NowCup).cup.id, 'ok');
      });

      test('equal end times keep the list order', () {
        final result = pickHomeNow(
          invites: const [],
          cups: cups([cup('first'), cup('second')]),
        );
        expect((result! as NowCup).cup.id, 'first');
      });

      test('a finished cup is never used', () {
        final result = pickHomeNow(
          invites: const [],
          cups: MyCups(running: const [], finished: [cup('done')]),
        );
        expect(result, isNull);
      });

      test('a cup wins over a challenge', () {
        final result = pickHomeNow(
          invites: const [],
          cups: cups([cup('a')]),
          challenges: week([challenge(ChallengeKey.playGames, 2, 3)]),
        );
        expect(result, isA<NowCup>());
      });
    });

    group('challenges', () {
      test('exactly half done is usable', () {
        final result = pickHomeNow(
          invites: const [],
          challenges: week([challenge(ChallengeKey.playGames, 2, 4)]),
        );
        expect(result, isA<NowChallenge>());
      });

      test('just under half is not', () {
        final result = pickHomeNow(
          invites: const [],
          challenges: week([challenge(ChallengeKey.playGames, 1, 3)]),
        );
        expect(result, isNull);
      });

      test('an earned challenge is never used', () {
        final result = pickHomeNow(
          invites: const [],
          challenges: week([
            challenge(ChallengeKey.playGames, 3, 3, earned: true),
          ]),
        );
        expect(result, isNull);
      });

      test('zero progress is not usable', () {
        final result = pickHomeNow(
          invites: const [],
          challenges: week([challenge(ChallengeKey.playGames, 0, 0)]),
        );
        expect(result, isNull);
      });

      test('the highest fraction wins', () {
        final result = pickHomeNow(
          invites: const [],
          challenges: week([
            challenge(ChallengeKey.playGames, 2, 4),
            challenge(ChallengeKey.playRounds, 9, 10),
            challenge(ChallengeKey.scorePoints, 3, 4),
          ]),
        );
        expect(
          (result! as NowChallenge).challenge.key,
          ChallengeKey.playRounds,
        );
      });

      test('a tie keeps the list order', () {
        final result = pickHomeNow(
          invites: const [],
          challenges: week([
            challenge(ChallengeKey.spotImpostor, 3, 4),
            challenge(ChallengeKey.playRounds, 6, 8),
          ]),
        );
        expect(
          (result! as NowChallenge).challenge.key,
          ChallengeKey.spotImpostor,
        );
      });

      test('carries the time left of the week', () {
        final data = week([challenge(ChallengeKey.playGames, 2, 3)]);
        final result = pickHomeNow(invites: const [], challenges: data);
        expect((result! as NowChallenge).timeLeft, data.timeLeft);
      });
    });
  });
}
