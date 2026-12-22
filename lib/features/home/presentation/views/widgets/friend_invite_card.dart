import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// "A friend invited you to play": the newest invite, with Join and Not now.
class FriendInviteCard extends StatelessWidget {
  const FriendInviteCard({
    super.key,
    required this.invite,
    required this.isJoining,
    required this.disabled,
    required this.onJoin,
    required this.onDecline,
  });

  final FriendRoomInvite invite;

  /// This invite is being accepted: Join shows a spinner.
  final bool isJoining;

  /// Another invite is being accepted: no button reacts.
  final bool disabled;
  final VoidCallback onJoin;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final name = invite.inviter.displayName;

    return Container(
      key: const Key('home-friend-invite-card'),
      margin: EdgeInsetsDirectional.only(bottom: tokens.spacing.lg),
      padding: EdgeInsetsDirectional.all(tokens.spacing.md),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              FriendPersonAvatar(person: invite.inviter),
              SizedBox(width: tokens.spacing.md),
              Expanded(
                child: Text(
                  l10n.friendInviteCardText(name),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: tokens.spacing.md),
          Row(
            children: [
              Expanded(
                child: GameButton(
                  key: const Key('friend-invite-join'),
                  label: l10n.friendInviteJoin,
                  size: GameButtonSize.md,
                  isLoading: isJoining,
                  onPressed: disabled ? null : onJoin,
                ),
              ),
              SizedBox(width: tokens.spacing.sm),
              Expanded(
                child: GameButton(
                  key: const Key('friend-invite-not-now'),
                  variant: GameButtonVariant.secondary,
                  label: l10n.friendInviteNotNow,
                  size: GameButtonSize.md,
                  onPressed: disabled || isJoining ? null : onDecline,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
