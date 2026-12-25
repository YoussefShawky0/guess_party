import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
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
    required this.actions,
    this.icon,
    this.messageSize = 16,
  });

  final String title;
  final String message;
  final List<Widget> actions;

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
      actions: actions,
    );
  }
}
