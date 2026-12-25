import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The shell every confirmation or notice dialog shares: a heavy title with
/// an optional icon, one soft message and the caller's buttons.
///
/// The caller keeps `showDialog`, the button handlers and `Navigator.pop`.
class GameDialog extends StatelessWidget {
  const GameDialog({
    super.key,
    required this.title,
    required this.message,
    this.actions,
    this.icon,
    this.messageSize = 16,
  });

  final String title;
  final String message;

  /// Null: the dialog only tells something, so one wide OK button closes it.
  final List<Widget>? actions;

  /// Small decoration in front of the title; screen readers skip it.
  final Widget? icon;
  final double messageSize;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final titleText = Text(
      title,
      style: Theme.of(
        context,
      ).textTheme.headlineSmall?.copyWith(color: colors.textPrimary),
    );
    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: icon == null
          ? titleText
          : Row(
              children: [
                ExcludeSemantics(child: icon),
                const SizedBox(width: 12),
                Expanded(child: titleText),
              ],
            ),
      content: Text(
        message,
        style: softText(
          context,
          size: messageSize,
          color: colors.textSecondary,
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions:
          actions ??
          [
            SizedBox(
              width: double.maxFinite,
              child: GameButton(
                label: context.l10n.ok,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
    );
  }
}
