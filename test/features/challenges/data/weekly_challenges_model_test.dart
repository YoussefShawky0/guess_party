import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/challenges/data/models/weekly_challenges_model.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';

import '../challenges_test_data.dart';

void main() {
  test('reads the example of the plan', () {
    final data = WeeklyChallengesModel.fromJson(
      challengesJson(
        overrides: {
          'newly_earned': ['spot_impostor'],
        },
      ),
    );

    expect(data.weekStart, '2026-12-19');
    expect(data.endsIn, const Duration(seconds: 262800));
    expect(data.streak, 2);
    expect(data.earnedCount, 1);
    expect(data.total, 3);
    expect(data.challenges.map((c) => c.key), [
      ChallengeKey.playRounds,
      ChallengeKey.spotImpostor,
      ChallengeKey.differentPlayers,
    ]);
    final first = data.challenges.first;
    expect([first.progress, first.target, first.earned], [4, 5, false]);
    expect(first.fraction, closeTo(0.8, 1e-9));
    expect(data.newlyEarned, [ChallengeKey.spotImpostor]);
    expect(data.isPerfect, isFalse);
    expect(data.keepsStreak, isFalse);
    expect(data.challenge(ChallengeKey.spotImpostor)?.earned, isTrue);
    expect(data.challenge(ChallengeKey.playGames), isNull);
  });

  test('numbers that arrive as 3.0 are accepted', () {
    final data = WeeklyChallengesModel.fromJson(
      challengesJson(
        overrides: {
          'ends_in_seconds': 100.0,
          'streak': 4.0,
          'earned_count': 1.0,
          'challenges': [
            challengeJson('play_rounds', progress: 2.0, target: 5.0),
          ],
        },
      ),
    );
    expect(data.endsIn, const Duration(seconds: 100));
    expect(data.streak, 4);
    expect(data.challenges.single.progress, 2);
  });

  test('an unknown key is skipped but still counted', () {
    final data = WeeklyChallengesModel.fromJson(
      challengesJson(
        overrides: {
          'earned_count': 2,
          'challenges': [
            challengeJson('play_rounds', progress: 5, earned: true),
            // Not even the usual shape: an old app must not choke on it.
            {
              'key': 'brand_new_thing',
              'extra': [1, 2],
            },
            challengeJson('different_players', target: 3),
          ],
          'newly_earned': ['brand_new_thing', 'play_rounds'],
        },
      ),
    );

    expect(data.challenges.map((c) => c.key), [
      ChallengeKey.playRounds,
      ChallengeKey.differentPlayers,
    ]);
    expect(data.total, 3);
    expect(data.earnedCount, 2);
    expect(data.newlyEarned, [ChallengeKey.playRounds]);
  });

  test('progress is capped and an earned challenge is full', () {
    final data = WeeklyChallengesModel.fromJson(
      challengesJson(
        overrides: {
          'earned_count': 1,
          'challenges': [
            challengeJson('play_rounds', progress: 9, target: 5),
            challengeJson(
              'spot_impostor',
              progress: 1,
              target: 2,
              earned: true,
            ),
          ],
        },
      ),
    );
    expect(data.challenges[0].progress, 5);
    expect(data.challenges[1].progress, 2);
    expect(data.challenges[1].fraction, 1);
  });

  test('a newly earned key is announced once and only if it is shown', () {
    final data = WeeklyChallengesModel.fromJson(
      challengesJson(
        overrides: {
          'newly_earned': [
            'spot_impostor',
            'spot_impostor',
            // Known, but not earned in the list: contradicts itself.
            'play_rounds',
          ],
        },
      ),
    );
    expect(data.newlyEarned, [ChallengeKey.spotImpostor]);
  });

  test('a week with all three done is perfect', () {
    final data = WeeklyChallengesModel.fromJson(perfectJson());
    expect(data.isPerfect, isTrue);
    expect(data.keepsStreak, isTrue);
  });

  group('time left', () {
    TimeLeft left(Duration d) => TimeLeft.of(d);

    test('days when at least one full day remains', () {
      expect(left(const Duration(days: 1)), left(const Duration(hours: 47)));
      expect(left(const Duration(hours: 47)).unit, TimeLeftUnit.days);
      expect(left(const Duration(seconds: 262800)).count, 3);
    });

    test('else hours, else less than an hour', () {
      expect(
        left(const Duration(hours: 23, minutes: 59)).unit,
        TimeLeftUnit.hours,
      );
      expect(left(const Duration(hours: 23, minutes: 59)).count, 23);
      expect(left(const Duration(hours: 1)).count, 1);
      expect(left(const Duration(minutes: 59)).unit, TimeLeftUnit.lessThanHour);
      expect(left(Duration.zero).unit, TimeLeftUnit.lessThanHour);
    });
  });

  final bad = <String, Object?>{
    'not a map': 'nope',
    'null': null,
    'missing challenges': {...challengesJson()}..remove('challenges'),
    'challenges not a list': challengesJson(overrides: {'challenges': {}}),
    'missing newly_earned': {...challengesJson()}..remove('newly_earned'),
    'newly_earned holds a number': challengesJson(
      overrides: {
        'newly_earned': [1],
      },
    ),
    'bad week_start': challengesJson(overrides: {'week_start': 'Saturday'}),
    'impossible week_start': challengesJson(
      overrides: {'week_start': '2026-13-45'},
    ),
    'week_start missing': {...challengesJson()}..remove('week_start'),
    'negative time left': challengesJson(overrides: {'ends_in_seconds': -1}),
    'time left as text': challengesJson(overrides: {'ends_in_seconds': '5'}),
    'fractional streak': challengesJson(overrides: {'streak': 1.5}),
    'negative streak': challengesJson(overrides: {'streak': -1}),
    'earned_count above the challenges': challengesJson(
      overrides: {'earned_count': 4},
    ),
    'earned_count below the ones shown as earned': challengesJson(
      overrides: {'earned_count': 0},
    ),
    'entry that is not a map': challengesJson(
      overrides: {
        'challenges': ['play_rounds'],
      },
    ),
    'entry without a key': challengesJson(
      overrides: {
        'challenges': [
          {'progress': 1, 'target': 2, 'earned': false},
        ],
      },
    ),
    'zero target': challengesJson(
      overrides: {
        'earned_count': 0,
        'challenges': [challengeJson('play_rounds', target: 0)],
      },
    ),
    'negative progress': challengesJson(
      overrides: {
        'earned_count': 0,
        'challenges': [challengeJson('play_rounds', progress: -1)],
      },
    ),
    'earned as text': challengesJson(
      overrides: {
        'earned_count': 0,
        'challenges': [challengeJson('play_rounds', earned: 'yes')],
      },
    ),
    'the same key twice': challengesJson(
      overrides: {
        'earned_count': 0,
        'challenges': [
          challengeJson('play_rounds'),
          challengeJson('play_rounds'),
        ],
      },
    ),
  };

  for (final entry in bad.entries) {
    test('rejects ${entry.key}', () {
      expect(
        () => WeeklyChallengesModel.fromJson(entry.value),
        throwsFormatException,
      );
    });
  }
}
