import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Reveal / next player / start game button.
class RoleRevealActionButton extends StatelessWidget {
  final bool isRoleRevealed;
  final bool isLastPlayer;
  final bool isTablet;

  /// Null shows the disabled look (role not scratched yet, or starting).
  final VoidCallback? onPressed;

  const RoleRevealActionButton({
    super.key,
    required this.isRoleRevealed,
    required this.isLastPlayer,
    required this.isTablet,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    // Only the "next player" arrow is directional; play and eye are not.
    // GameButton sizes and colors the icon through IconTheme.
    final Widget icon = isRoleRevealed && !isLastPlayer
        ? const Icon(Icons.arrow_forward_rounded)
        : Icon(
            isRoleRevealed
                ? Icons.play_arrow_rounded
                : Icons.visibility_rounded,
          );

    return GameButton(
      label: isRoleRevealed
          ? (isLastPlayer
                ? context.l10n.startGameExclamation
                : context.l10n.nextPlayer)
          : context.l10n.revealMyRole,
      icon: icon,
      onPressed: onPressed,
    );
  }
}
