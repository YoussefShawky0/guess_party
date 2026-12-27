import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The pinned action of a setup step. Sits above the keyboard-safe area; a
/// short line above the button says why it is off.
class SetupBottomBar extends StatelessWidget {
  const SetupBottomBar({
    super.key,
    required this.label,
    required this.onPressed,
    this.disabledReason,
    this.onBlockedTap,
    this.isLoading = false,
    this.icon,
  });

  final String label;

  /// Null: the button is off.
  final VoidCallback? onPressed;

  /// Shown above the button while it is off.
  final String? disabledReason;

  /// Called when the player taps the button while it is off.
  final VoidCallback? onBlockedTap;
  final bool isLoading;
  final Widget? icon;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final reason = onPressed == null ? disabledReason : null;

    Widget button = GameButton(
      key: const Key('setup-primary-button'),
      onPressed: onPressed,
      isLoading: isLoading,
      icon: icon,
      label: label,
    );
    if (onPressed == null && !isLoading && onBlockedTap != null) {
      button = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onBlockedTap,
        child: button,
      );
    }

    return DecoratedBox(
      key: const Key('setup-bottom-bar'),
      decoration: BoxDecoration(
        color: colors.background,
        border: Border(top: BorderSide(color: colors.cardBorder)),
      ),
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                18,
                tokens.spacing.md,
                18,
                tokens.spacing.md,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (reason != null)
                    Padding(
                      padding: EdgeInsets.only(bottom: tokens.spacing.sm),
                      child: Text(
                        reason,
                        key: const Key('setup-disabled-reason'),
                        textAlign: TextAlign.center,
                        style: softText(
                          context,
                          color: isDark
                              ? AppColors.warning
                              : AppColors.warningOnLight,
                        ),
                      ),
                    ),
                  button,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
