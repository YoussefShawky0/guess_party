import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/small_game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Who is signed in: the saved face, name, "guest account" or the email, and
/// a compact "Secure" button while the account can still be secured. With no
/// saved avatar the face is the default one for the user id.
class SettingsAccountCard extends StatelessWidget {
  const SettingsAccountCard({
    super.key,
    required this.session,
    required this.onSecure,
    this.avatarId,
  });

  final AuthSessionService session;
  final VoidCallback onSecure;
  final String? avatarId;

  bool get _canSecure =>
      session.isAnonymous || session.isLegacyAccount || session.needsPassword;

  /// Guest, or the email (never the made-up address of an old account).
  String? _line(BuildContext context) {
    if (session.isAnonymous) return context.l10n.settingsGuestAccount;
    if (session.isLegacyAccount) return null;
    return session.currentEmail;
  }

  @override
  Widget build(BuildContext context) {
    final name = session.currentUsername;
    final line = _line(context);
    final face = AvatarCatalog.resolve(
      avatarId,
      seed: session.currentUserId ?? name,
    );

    return Container(
      key: const Key('settings-account-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          PlayerAvatar(name: name, size: 54, avatarId: face),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 19,
                    color: AppColors.of(context).textPrimary,
                  ),
                ),
                if (line != null)
                  Text(
                    line,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: softText(context),
                  ),
              ],
            ),
          ),
          if (_canSecure) ...[
            const SizedBox(width: 12),
            SmallGameButton(
              key: const Key('settings-secure'),
              label: context.l10n.settingsSecureShort,
              semanticLabel: context.l10n.secureAccount,
              onPressed: onSecure,
            ),
          ],
        ],
      ),
    );
  }
}
