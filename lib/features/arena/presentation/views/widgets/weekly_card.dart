import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

class WeeklyCard extends StatelessWidget {
  const WeeklyCard({super.key, required this.data});

  final WeeklyChallenges data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context).textTheme;
    final l10n = context.l10n;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lineColor = dark ? const Color(0xFF1C426D) : Colors.white30;
    final soft = softText(context, size: 13, color: Colors.white);

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 13, 16, 0),
      decoration: BoxDecoration(
        color: AppColors.of(context).surfaceLight,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                flex: 3,
                child: Semantics(
                  header: true,
                  child: Text(
                    l10n.challengesTitle,
                    style: theme.titleLarge!.copyWith(
                      color: Colors.white,
                      fontSize: 22,
                      height: 1.3,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 2,
                fit: FlexFit.tight,
                child: Text(
                  key: const Key('challenges-time-left'),
                  timeLeftText(l10n, data.timeLeft),
                  textAlign: TextAlign.end,
                  style: soft,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final (index, challenge) in data.challenges.indexed) ...[
            if (index > 0) Divider(height: 1, thickness: 1, color: lineColor),
            _ChallengeRow(challenge: challenge, soft: soft),
          ],
          if (data.isPerfect)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Column(
                key: const Key('challenges-perfect-week'),
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.challengesPerfectWeek,
                    style: theme.labelLarge!.copyWith(
                      color: Colors.white,
                      fontSize: 16,
                    ),
                  ),
                  Text(l10n.challengesNewOnSaturday, style: soft),
                ],
              ),
            ),
          _BottomLine(data: data, soft: soft),
        ],
      ),
    );
  }
}

/// The one short line at the bottom: the streak and its hint, and a small
/// button that opens the rule of what counts.
class _BottomLine extends StatelessWidget {
  const _BottomLine({required this.data, required this.soft});

  final WeeklyChallenges data;
  final TextStyle soft;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Row(
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Wrap(
              key: const Key('challenges-streak-card'),
              spacing: 4,
              children: [
                if (data.streak > 0)
                  Text(
                    key: const Key('challenges-streak-value'),
                    l10n.challengesStreakWeeks(data.streak),
                    style: soft,
                  ),
                Text(
                  key: const Key('challenges-streak-hint'),
                  data.keepsStreak
                      ? l10n.challengesStreakSafe
                      : l10n.challengesKeepStreakHint,
                  style: soft,
                ),
              ],
            ),
          ),
        ),
        IconButton(
          key: const Key('challenges-rule-info'),
          tooltip: l10n.challengesTitle,
          constraints: const BoxConstraints.tightFor(width: 44, height: 44),
          icon: const Icon(Icons.info_outline, color: Colors.white, size: 22),
          onPressed: () => showDialog<void>(
            context: context,
            builder: (dialogContext) => GameDialog(
              title: l10n.challengesTitle,
              message: l10n.challengesRule,
              messageKey: const Key('challenges-rule'),
              actions: [
                SizedBox(
                  width: double.maxFinite,
                  child: GameButton(
                    label: l10n.gotIt,
                    onPressed: () => Navigator.of(dialogContext).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow({required this.challenge, required this.soft});

  final WeeklyChallenge challenge;
  final TextStyle soft;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final l10n = context.l10n;
    final id = challenge.key.wireName;
    final earned = challenge.earned;
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Padding(
      key: Key('challenge-card-$id'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          FeatureIcon(
            earned
                ? GameFeature.shield
                : switch (challenge.key) {
                    ChallengeKey.playRounds => GameFeature.mask,
                    ChallengeKey.playGames => GameFeature.gamepad,
                    ChallengeKey.playCategories => GameFeature.words,
                    ChallengeKey.spotImpostor => GameFeature.search,
                    ChallengeKey.scorePoints => GameFeature.target,
                    ChallengeKey.gamesWithFriend ||
                    ChallengeKey.differentPlayers ||
                    ChallengeKey.differentFriends => GameFeature.friends,
                  },
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Expanded(
                      flex: 2,
                      child: Text(
                        challengeTitle(l10n, challenge.key, challenge.target),
                        style: Theme.of(context).textTheme.labelLarge!.copyWith(
                          color: Colors.white,
                          fontSize: 16,
                          height: 1.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      fit: FlexFit.tight,
                      child: Text(
                        key: Key(
                          earned
                              ? 'challenge-done-$id'
                              : 'challenge-progress-$id',
                        ),
                        earned
                            ? l10n.challengeDone
                            : l10n.challengeProgressOf(
                                challenge.progress,
                                challenge.target,
                              ),
                        textAlign: TextAlign.end,
                        style: soft,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: challenge.fraction,
                    minHeight: 9,
                    borderRadius: BorderRadius.circular(9),
                    color: tokens.reward.gold,
                    // A dark track on the blue card, in both themes.
                    backgroundColor: dark
                        ? AppColors.of(context).background
                        : AppColors.buttonPrimaryEdge,
                    stopIndicatorColor: Colors.transparent,
                    trackGap: 0,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
