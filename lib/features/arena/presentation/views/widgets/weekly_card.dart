import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

class WeeklyCard extends StatelessWidget {
  const WeeklyCard({super.key, required this.data});

  final WeeklyChallenges data;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final titleStyle = theme.titleLarge!.copyWith(
      color: Colors.white,
      fontSize: 20,
    );
    final labelStyle = theme.labelLarge!.copyWith(
      color: Colors.white,
      fontSize: 14,
    );

    return Container(
      padding: EdgeInsets.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: AppColors.of(context).surfaceLight,
        borderRadius: BorderRadius.circular(tokens.radius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Semantics(
                  header: true,
                  child: Text(l10n.challengesTitle, style: titleStyle),
                ),
              ),
              SizedBox(width: tokens.spacing.sm),
              Flexible(
                flex: 2,
                fit: FlexFit.tight,
                child: Text(
                  key: const Key('challenges-time-left'),
                  timeLeftText(l10n, data.timeLeft),
                  textAlign: TextAlign.end,
                  style: labelStyle,
                ),
              ),
            ],
          ),
          SizedBox(height: tokens.spacing.md),
          for (final (index, challenge) in data.challenges.indexed) ...[
            if (index > 0)
              Divider(
                height: tokens.spacing.lg,
                thickness: 1,
                color: Colors.white24,
              ),
            _ChallengeRow(challenge: challenge, labelStyle: labelStyle),
          ],
          SizedBox(height: tokens.spacing.md),
          Wrap(
            key: const Key('challenges-streak-card'),
            spacing: tokens.spacing.xs,
            children: [
              if (data.streak > 0)
                Text(
                  key: const Key('challenges-streak-value'),
                  l10n.challengesStreakWeeks(data.streak),
                  style: labelStyle,
                ),
              Text(
                key: const Key('challenges-streak-hint'),
                data.keepsStreak
                    ? l10n.challengesStreakSafe
                    : l10n.challengesKeepStreakHint,
                style: labelStyle,
              ),
            ],
          ),
          if (data.isPerfect) ...[
            SizedBox(height: tokens.spacing.sm),
            Column(
              key: const Key('challenges-perfect-week'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.challengesPerfectWeek,
                  style: labelStyle.copyWith(fontSize: 16),
                ),
                Text(l10n.challengesNewOnSaturday, style: labelStyle),
              ],
            ),
          ],
          SizedBox(height: tokens.spacing.sm),
          Text(
            key: const Key('challenges-rule'),
            l10n.challengesRule,
            style: labelStyle.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow({required this.challenge, required this.labelStyle});

  final WeeklyChallenge challenge;
  final TextStyle labelStyle;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final l10n = context.l10n;
    final id = challenge.key.wireName;
    final earned = challenge.earned;

    return Column(
      key: Key('challenge-card-$id'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            FeatureIcon(
              earned ? GameFeature.shield : GameFeature.target,
              size: 28,
            ),
            SizedBox(width: tokens.spacing.sm),
            Expanded(
              flex: 2,
              child: Text(
                challengeTitle(l10n, challenge.key, challenge.target),
                style: labelStyle.copyWith(fontSize: 16),
              ),
            ),
            SizedBox(width: tokens.spacing.sm),
            Flexible(
              fit: FlexFit.tight,
              child: Text(
                key: Key(
                  earned ? 'challenge-done-$id' : 'challenge-progress-$id',
                ),
                earned
                    ? l10n.challengeDone
                    : l10n.challengeProgressOf(
                        challenge.progress,
                        challenge.target,
                      ),
                textAlign: TextAlign.end,
                style: labelStyle,
              ),
            ),
          ],
        ),
        SizedBox(height: tokens.spacing.xs),
        ExcludeSemantics(
          child: LinearProgressIndicator(
            value: challenge.fraction,
            minHeight: 10,
            borderRadius: BorderRadius.circular(tokens.radius.pill),
            color: tokens.reward.gold,
            backgroundColor: Colors.white24,
            stopIndicatorColor: Colors.transparent,
            trackGap: 0,
          ),
        ),
      ],
    );
  }
}
