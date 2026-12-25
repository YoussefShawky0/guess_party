import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

class StartGameButton extends StatelessWidget {
  const StartGameButton({
    super.key,
    required this.onPressed,
    required this.isEnabled,
    required this.playerCount,
  });

  final VoidCallback onPressed;
  final bool isEnabled;
  final int playerCount;

  @override
  Widget build(BuildContext context) {
    final needed = GameConstants.minPlayers - playerCount;
    final l10n = context.l10n;
    final reason = needed > 0
        ? l10n.waitingStageStartNeeds(needed)
        : !isEnabled
        ? l10n.waitingStageStarting
        : null;
    final gold = Theme.of(context).brightness == Brightness.dark
        ? GameTokens.of(context).reward.gold
        : AppColors.of(context).textPrimary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (reason != null) ...[
          Text(
            reason,
            textAlign: TextAlign.center,
            style: softText(context, color: gold),
          ),
          const SizedBox(height: 8),
        ],
        GameButton(
          onPressed: isEnabled && needed <= 0 ? onPressed : null,
          label: l10n.waitingStageStart,
          semanticHint: l10n.startGameHint,
        ),
      ],
    );
  }
}
