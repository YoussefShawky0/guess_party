import 'package:flutter/material.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/small_game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'settings_text_width.dart';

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

  String? _line(BuildContext context) {
    if (session.isAnonymous) return context.l10n.settingsGuestAccount;
    // Legacy accounts may have a placeholder address.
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
    final nameStyle = Theme.of(context).textTheme.headlineSmall!.copyWith(
      fontSize: 23,
      height: 1.2,
      color: Colors.white,
    );
    final lineStyle = softText(context, color: Colors.white);
    const avatarSize = 66.0;
    const ring = 3.0;
    const gap = 13.0;
    final label = context.l10n.settingsSecureShort;
    final secure = _canSecure
        ? SmallGameButton(
            key: const Key('settings-secure'),
            label: label,
            semanticLabel: context.l10n.secureAccount,
            onPressed: onSecure,
            gold: true,
          )
        : null;
    final identity = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: nameStyle,
        ),
        if (line != null) ...[
          const SizedBox(height: 6),
          Text(
            line,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: lineStyle,
          ),
        ],
      ],
    );

    return LayoutBuilder(
      key: const Key('settings-account-card'),
      builder: (context, constraints) {
        final stack =
            secure != null &&
            avatarSize +
                    gap * 2 +
                    settingsTextWidth(context, name, nameStyle) +
                    settingsTextWidth(
                      context,
                      label,
                      SmallGameButton.labelStyle(context, gold: true),
                    ) +
                    SmallGameButton.goldHorizontalPadding * 2 >
                constraints.maxWidth;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DecoratedBox(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(ring),
                    child: PlayerAvatar(
                      name: name,
                      size: avatarSize - ring * 2,
                      avatarId: face,
                    ),
                  ),
                ),
                const SizedBox(width: gap),
                Expanded(child: identity),
                if (secure != null && !stack) ...[
                  const SizedBox(width: gap),
                  secure,
                ],
              ],
            ),
            if (secure != null && stack)
              Align(alignment: AlignmentDirectional.centerEnd, child: secure),
          ],
        );
      },
    );
  }
}
