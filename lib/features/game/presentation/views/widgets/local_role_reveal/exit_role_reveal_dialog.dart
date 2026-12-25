import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

/// Confirms leaving the role reveal. Null when dismissed.
Future<bool?> showExitRoleRevealDialog(BuildContext context) {
  return showDialog<bool>(
    context: context,
    builder: (context) => GameDialog(
      title: context.l10n.exitRoleReveal,
      message: context.l10n.exitRoleRevealMessage,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.of(context).textMuted,
          ),
          child: Text(context.l10n.stay),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
          child: Text(context.l10n.exit),
        ),
      ],
    ),
  );
}
