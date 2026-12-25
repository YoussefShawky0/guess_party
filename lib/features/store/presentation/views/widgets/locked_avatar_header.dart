import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// The top of the locked-avatar sheet: the close button and the avatar large.
class LockedAvatarHeader extends StatelessWidget {
  const LockedAvatarHeader({
    super.key,
    required this.avatarId,
    required this.number,
    this.packTitle,
  });

  final String avatarId;

  /// The avatar's place in the catalogue, counted from 1.
  final int number;

  /// Null when the avatar belongs to no pack.
  final String? packTitle;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = packTitle;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: IconButton(
            key: const Key('locked-close'),
            tooltip: l10n.lockedAvatarClose,
            icon: const Icon(Icons.close_rounded),
            color: AppColors.of(context).textSecondary,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        Center(
          child: Semantics(
            label: title == null
                ? l10n.avatarOption(number)
                : l10n.lockedAvatarPreview(number, title),
            image: true,
            excludeSemantics: true,
            child: PlayerAvatar(
              key: const Key('locked-avatar-large'),
              name: '',
              size: 112,
              avatarId: avatarId,
            ),
          ),
        ),
      ],
    );
  }
}
