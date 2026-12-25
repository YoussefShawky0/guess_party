import 'dart:async';

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/now_frame.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// A friend's invite: the card is not a button, only Enter and Not now are.
class InviteNow extends StatelessWidget {
  const InviteNow({
    super.key,
    required this.cubit,
    required this.invite,
    required this.isJoining,
    required this.onJoin,
  });

  final FriendInvitesCubit cubit;
  final FriendRoomInvite invite;

  /// This invite is being accepted: Enter shows a spinner.
  final bool isJoining;

  /// The owner waits for the answer, not this card: a live update may take
  /// the invite off the screen before the answer arrives.
  final VoidCallback onJoin;

  void _decline() {
    // Telling the server is best effort; Home looks the same without it.
    try {
      unawaited(cubit.decline(invite).catchError((_) {}));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final name = invite.inviter.displayName;
    final title = l10n.homeInviteTitle(name);
    final body = l10n.homeInviteBody;

    return NowFrame(
      key: const Key('home-friend-invite-card'),
      leading: FriendPersonAvatar(
        person: invite.inviter,
        size: NowFrame.leadingSize,
      ),
      title: title,
      body: body,
      semanticLabel: '$title. $body',
      footer: Row(
        children: [
          Expanded(
            child: GameButton(
              key: const Key('friend-invite-join'),
              label: l10n.homeInviteEnter,
              variant: GameButtonVariant.reward,
              size: GameButtonSize.md,
              isLoading: isJoining,
              onPressed: onJoin,
            ),
          ),
          SizedBox(width: tokens.spacing.sm),
          TextButton(
            key: const Key('friend-invite-not-now'),
            onPressed: isJoining ? null : _decline,
            style: TextButton.styleFrom(
              minimumSize: const Size(64, 44),
              foregroundColor: AppColors.of(context).textSecondary,
              textStyle: Theme.of(
                context,
              ).textTheme.labelLarge!.copyWith(fontSize: 14),
            ),
            child: Text(l10n.friendInviteNotNow),
          ),
        ],
      ),
    );
  }
}
