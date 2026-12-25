import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// What the pack holds: its name, a line about it and its avatars, with the
/// one on the sheet ringed. Ends with the space before the buy button.
class LockedAvatarPackInfo extends StatelessWidget {
  const LockedAvatarPackInfo({
    super.key,
    required this.avatarId,
    required this.title,
    required this.body,
    required this.packAvatars,
  });

  final String avatarId;
  final String title;
  final String body;
  final List<String> packAvatars;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(height: tokens.spacing.md),
        Semantics(
          header: true,
          child: Text(
            title,
            key: const Key('locked-pack-title'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        SizedBox(height: tokens.spacing.xs),
        Text(
          body,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textSecondary, fontSize: 14),
        ),
        SizedBox(height: tokens.spacing.md),
        ExcludeSemantics(
          child: Wrap(
            key: const Key('locked-pack-avatars'),
            alignment: WrapAlignment.center,
            spacing: tokens.spacing.sm,
            runSpacing: tokens.spacing.sm,
            children: [
              for (final id in packAvatars)
                Container(
                  key: Key('locked-pack-avatar-$id'),
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: id == avatarId
                          ? AppColors.primary
                          : Colors.transparent,
                      width: 2,
                    ),
                  ),
                  child: PlayerAvatar(name: '', size: 36, avatarId: id),
                ),
            ],
          ),
        ),
        SizedBox(height: tokens.spacing.lg),
      ],
    );
  }
}
