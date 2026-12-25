import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

/// The host's "are you sure?" before ending a phase early. True when they
/// confirmed. Callers check `context.mounted` before acting on the answer.
Future<bool> confirmOnlineSkip(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => GameDialog(
      title: title,
      message: message,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.of(dialogContext).textMuted,
          ),
          child: Text(dialogContext.l10n.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text(dialogContext.l10n.skip),
        ),
      ],
    ),
  );
  return confirmed == true;
}
