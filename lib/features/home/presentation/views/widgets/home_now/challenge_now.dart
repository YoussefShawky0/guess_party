import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/now_frame.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// A weekly challenge that is at least half done: what is left, then the goal
/// and the time, then a bar.
class ChallengeNow extends StatelessWidget {
  const ChallengeNow({
    super.key,
    required this.challenge,
    required this.timeLeft,
    required this.onOpen,
  });

  final WeeklyChallenge challenge;
  final TimeLeft timeLeft;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final left = math.max(1, challenge.target - challenge.progress);
    final title = challengeLeftText(l10n, challenge.key, left);
    // Wrapped in direction isolates, so digits inside cannot reorder the
    // sentence around them.
    final time = '\u2068${timeLeftText(l10n, timeLeft)}\u2069';
    final goal = challengeTitle(l10n, challenge.key, challenge.target);
    final body = challenge.key == ChallengeKey.spotImpostor && left == 1
        ? l10n.homeChallengeSpotOne(time)
        : l10n.homeChallengeGoal(time);

    return NowFrame(
      key: const Key('home-now-challenge'),
      leading: const FeatureIcon(
        GameFeature.target,
        size: NowFrame.leadingSize,
      ),
      title: title,
      body: body,
      semanticLabel:
          '$title. $goal. $body. '
          '${l10n.challengeProgressOf(challenge.progress, challenge.target)}',
      footer: ExcludeSemantics(
        child: LinearProgressIndicator(
          key: const Key('home-now-progress'),
          value: challenge.fraction,
          minHeight: 10,
          borderRadius: BorderRadius.circular(tokens.radius.pill),
          color: tokens.reward.gold,
          backgroundColor: AppColors.of(
            context,
          ).cardBorder.withValues(alpha: .35),
          stopIndicatorColor: Colors.transparent,
          trackGap: 0,
        ),
      ),
      onTap: onOpen,
    );
  }
}
