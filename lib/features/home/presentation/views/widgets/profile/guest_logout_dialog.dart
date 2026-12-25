import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

enum GuestLogoutChoice { secure, logOut }

/// A guest cannot get this account back: confirm first. Barrier tap and back
/// both cancel (null).
///
/// Both choices live in the content column (not `actions`), so they stack
/// centered and full width instead of an end-aligned bar.
Future<GuestLogoutChoice?> showGuestLogoutDialog(BuildContext context) {
  return showDialog<GuestLogoutChoice>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      backgroundColor: AppColors.of(dialogContext).surface,
      contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 12),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            dialogContext.l10n.guestLogoutWarning,
            textAlign: TextAlign.center,
            style: TextStyle(color: AppColors.of(dialogContext).textPrimary),
          ),
          const SizedBox(height: 20),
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
            onPressed: () =>
                Navigator.of(dialogContext).pop(GuestLogoutChoice.logOut),
            child: Text(dialogContext.l10n.logoutAnyway),
          ),
        ],
      ),
    ),
  );
}
