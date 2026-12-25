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
    this.title,
    this.message,
    this.actions,
    this.icon,
    this.messageSize = 16,
    this.messageKey,
    this.child,
  }) : assert(
         title != null || message != null || child != null,
         'A GameDialog needs something to show.',
       );

  /// Null: no heading (the message or [child] speaks for itself).
  final String? title;

  /// Null: no message line (the [child] carries the content).
  final String? message;

  /// Null: the dialog only tells something, so one wide OK button closes it.
  /// Empty: the buttons are in [child].
  final List<Widget>? actions;

  /// Small decoration in front of the title; screen readers skip it.
  final Widget? icon;
  final double messageSize;

  /// Key of the message text, for callers that need to find it.
  final Key? messageKey;

  /// Extra content under the message (a text field, a list of choices). When
  /// set, the whole content scrolls so a keyboard or large text never
  /// overflows.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final titleText = title == null
        ? null
        : Text(
            title!,
            style: Theme.of(
              context,
            ).textTheme.headlineSmall?.copyWith(color: colors.textPrimary),
          );
    final messageText = message == null
        ? null
        : Text(
            message!,
            key: messageKey,
            style: softText(
              context,
              size: messageSize,
              color: colors.textSecondary,
            ),
          );
    final Widget? content = child == null
        ? messageText
        : SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?messageText,
                if (messageText != null) const SizedBox(height: 16),
                child!,
              ],
            ),
          );
    return AlertDialog(
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: titleText == null || icon == null
          ? titleText
          : Row(
              children: [
                ExcludeSemantics(child: icon),
                const SizedBox(width: 12),
                Expanded(child: titleText),
              ],
            ),
      content: content,
      actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actions: (actions?.isEmpty ?? false)
          ? null
          : actions ??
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
