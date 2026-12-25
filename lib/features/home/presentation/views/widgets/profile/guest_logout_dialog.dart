import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

enum GuestLogoutChoice { secure, logOut }

/// A guest cannot get this account back: confirm first. Barrier tap and back
/// both cancel (null).
///
/// Both choices live in the content column (not `actions`), so they stack
/// centered and full width instead of an end-aligned bar.
Future<GuestLogoutChoice?> showGuestLogoutDialog(BuildContext context) {
  return showDialog<GuestLogoutChoice>(
    context: context,
    builder: (dialogContext) => GameDialog(
      message: dialogContext.l10n.guestLogoutWarning,
      actions: const [],
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GameButton(
            key: const Key('guest-logout-secure'),
            label: dialogContext.l10n.secureAccount,
            size: GameButtonSize.md,
            onPressed: () =>
                Navigator.of(dialogContext).pop(GuestLogoutChoice.secure),
          ),
          const SizedBox(height: 4),
          TextButton(
            key: const Key('guest-logout-anyway'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.of(dialogContext).textSecondary,
            ),
            onPressed: () =>
                Navigator.of(dialogContext).pop(GuestLogoutChoice.logOut),
            child: Text(dialogContext.l10n.logoutAnyway),
          ),
        ],
      ),
    ),
  );
}
