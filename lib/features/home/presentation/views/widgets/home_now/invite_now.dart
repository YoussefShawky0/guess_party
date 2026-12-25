import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/now_frame.dart';
import 'package:guess_party/l10n/l10n.dart';

/// A friend's invite in one row: avatar, text and a gold "Enter" pill.
///
/// "Not now" is the small X. The card can also be swiped away in either
/// direction.
class InviteNow extends StatelessWidget {
  const InviteNow({
    super.key,
    required this.invite,
    required this.isJoining,
    required this.onJoin,
    required this.onDecline,
  });

  final FriendRoomInvite invite;

  /// This invite is being accepted: Enter shows a spinner and the card cannot
  /// be swiped away.
  final bool isJoining;

  /// The owner waits for the answer, not this card: a live update may take
  /// the invite off the screen before the answer arrives.
  final VoidCallback onJoin;

  /// Called once the card was swiped away or declined with the X. The
  /// owner must take the card out of the tree.
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final title = l10n.homeInviteTitle(invite.inviter.displayName);
    final body = l10n.homeInviteBody;

    return Dismissible(
      key: ValueKey('dismiss-${invite.id}'),
      direction: isJoining
          ? DismissDirection.none
          : DismissDirection.horizontal,
      // No shrink step: the owner removes the card, and a fully dismissed
      // Dismissible must not be rebuilt.
      resizeDuration: null,
      onDismissed: (_) => onDecline(),
      child: NowFrame(
        key: const Key('home-friend-invite-card'),
        leading: FriendPersonAvatar(person: invite.inviter, size: 46),
        title: title,
        body: body,
        semanticLabel: '$title. $body',
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _EnterPill(isJoining: isJoining, onJoin: onJoin),
            IconButton(
              key: const Key('friend-invite-decline'),
              onPressed: isJoining ? null : onDecline,
              tooltip: l10n.friendInviteNotNow,
              icon: const Icon(Icons.close_rounded, size: 20),
              color: AppColors.of(context).textSecondary,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              padding: EdgeInsets.zero,
            ),
          ],
        ),
      ),
    );
  }
}

/// Small gold pill with a 44 px tap area. The label keeps its room while the
/// spinner shows, so the card does not jump.
class _EnterPill extends StatelessWidget {
  const _EnterPill({required this.isJoining, required this.onJoin});

  final bool isJoining;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final label = context.l10n.homeInviteEnter;
    final tokens = GameTokens.of(context);
    final style = Theme.of(context).textTheme.headlineSmall!.copyWith(
      fontSize: 16,
      color: AppColors.textDark,
    );

    return Semantics(
      container: true,
      button: true,
      enabled: !isJoining,
      label: label,
      excludeSemantics: true,
      onTap: isJoining ? null : onJoin,
      child: InkWell(
        key: const Key('friend-invite-join'),
        borderRadius: BorderRadius.circular(14),
        onTap: isJoining ? null : onJoin,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          child: Center(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: tokens.reward.gold,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 5,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Visibility(
                      visible: !isJoining,
                      maintainSize: true,
                      maintainAnimation: true,
                      maintainState: true,
                      child: Text(label, style: style),
                    ),
                    if (isJoining)
                      const SizedBox.square(
                        dimension: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: AppColors.textDark,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
