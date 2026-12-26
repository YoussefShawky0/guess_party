import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The one gold line over the voting cards: what to do now.
class VoteInstruction extends StatelessWidget {
  const VoteInstruction({super.key, required this.picked});

  final bool picked;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final l10n = context.l10n;
    return Text(
      picked ? l10n.voteConfirmOrChange : l10n.voteTapSuspect,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        // Gold on the dark room; the darker edge gold on a light page.
        color: dark ? AppColors.rewardGold : AppColors.rewardGoldEdge,
      ),
    );
  }
}
