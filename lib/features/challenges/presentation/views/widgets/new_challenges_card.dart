import 'package:flutter/material.dart';
import 'package:guess_party/shared/widgets/notice_card.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/l10n/l10n.dart';

/// "Challenge complete!" card shown on Game Over (Online Mode only).
class NewChallengesCard extends StatelessWidget {
  const NewChallengesCard({super.key, required this.challenges});

  /// The challenges that were just earned; never empty.
  final List<WeeklyChallenge> challenges;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return NoticeCard(
      key: const Key('new-challenges-card'),
      borderColor: AppColors.success,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          NoticeTitle(l10n.challengesCompleted(challenges.length)),
          const SizedBox(height: 12),
          for (final challenge in challenges)
            Padding(
              padding: const EdgeInsetsDirectional.only(bottom: 8),
              child: NoticeLine(
                icon: const Icon(
                  Icons.check_circle_rounded,
                  size: 20,
                  color: AppColors.success,
                ),
                text: challengeTitle(l10n, challenge.key, challenge.target),
              ),
            ),
        ],
      ),
    );
  }
}
