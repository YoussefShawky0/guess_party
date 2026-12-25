import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';

/// A calm "waiting for ..." line with a small spinner.
class OnlineWaitingNote extends StatelessWidget {
  const OnlineWaitingNote({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: tokens.spacing.lg,
        vertical: tokens.spacing.md,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.sm),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          SizedBox(width: tokens.spacing.md),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: softText(context, size: 14, color: colors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }
}
