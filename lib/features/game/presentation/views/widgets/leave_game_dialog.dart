import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

/// "Leave the game?" confirmation. Resolves to false when dismissed.
///
/// [leaveForeground] tints the "Leave" button label (null = theme default).
Future<bool> showLeaveGameDialog(
  BuildContext context, {
  Color? leaveForeground,
}) async {
  return await showDialog<bool>(
        context: context,
        builder: (ctx) => GameDialog(
          icon: Icon(
            Icons.warning_amber_rounded,
            color: AppColors.warning,
            size: 28,
          ),
          title: context.l10n.leaveGameTitle,
          message: context.l10n.leaveGameMessage,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.of(context).textMuted,
              ),
              child: Text(context.l10n.stay),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: leaveForeground,
              ),
              child: Text(context.l10n.leave),
            ),
          ],
        ),
      ) ??
      false;
}
