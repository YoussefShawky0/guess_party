import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Size of the control; also the room the podium reserves for it.
const double friendAddControlSize = 48;

/// Small "add friend" control next to a player on Game Over (Online Mode).
///
/// [relation] null (still loading, load failed, me) and [FriendRelation.blocked]
/// show nothing. [onPressed] is used for add and for accepting their request.
class FriendAddControl extends StatelessWidget {
  const FriendAddControl({
    super.key,
    required this.name,
    required this.relation,
    required this.busy,
    required this.onPressed,
  });

  final String name;
  final FriendRelation? relation;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);

    switch (relation) {
      case FriendRelation.none:
        return IconButton(
          key: const Key('friend-control-add'),
          tooltip: l10n.friendAddToFriends(name),
          icon: const Icon(Icons.person_add_alt_1_rounded),
          color: AppColors.primaryLight,
          onPressed: busy ? null : onPressed,
        );
      case FriendRelation.incoming:
        return IconButton(
          key: const Key('friend-control-accept'),
          tooltip: l10n.friendAcceptRequestFrom(name),
          icon: const Icon(Icons.how_to_reg_rounded),
          color: AppColors.success,
          onPressed: busy ? null : onPressed,
        );
      case FriendRelation.outgoing:
        return IconButton(
          key: const Key('friend-control-sent'),
          tooltip: l10n.friendRequestSentLabel,
          icon: const Icon(Icons.hourglass_top_rounded),
          disabledColor: colors.textMuted,
          onPressed: null,
        );
      case FriendRelation.friends:
        return Semantics(
          key: const Key('friend-control-friends'),
          label: l10n.friendAlreadyFriends,
          child: ExcludeSemantics(
            child: SizedBox(
              width: friendAddControlSize,
              height: friendAddControlSize,
              child: Icon(Icons.people_alt_rounded, color: AppColors.success),
            ),
          ),
        );
      case FriendRelation.blocked:
      case null:
        return const SizedBox.shrink();
    }
  }
}
