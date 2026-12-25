import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/now_frame.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/press_area.dart';

/// A friend's invite in one row: avatar, text and a gold "Enter" pill.
///
/// There is no visible "Not now": the card is swiped away in either direction,
/// and a screen reader gets the same thing as a custom action.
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

  /// Called once the card was swiped away or declined by a screen reader. The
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
        leading: FriendPersonAvatar(person: invite.inviter, size: 34),
        title: title,
        body: body,
        semanticLabel: '$title. $body',
        semanticActions: isJoining
            ? null
            : {
                CustomSemanticsAction(label: l10n.friendInviteNotNow):
                    onDecline,
              },
        trailing: _EnterPill(isJoining: isJoining, onJoin: onJoin),
      ),
    );
  }
}

/// Small gold pill with a 48 px tap area. The label keeps its room while the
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
      child: PressArea(
        key: const Key('friend-invite-join'),
        onTap: isJoining ? null : onJoin,
        focusColor: CrewSceneColors.onGlass,
        focusRadius: 14,
        builder: (context, pressed) => ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
          child: Center(
            child: PressScale(
              pressed: pressed,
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
      ),
    );
  }
}
