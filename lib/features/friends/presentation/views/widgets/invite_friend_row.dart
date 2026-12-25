part of 'invite_friends_sheet.dart';

class _FriendInviteRow extends StatelessWidget {
  const _FriendInviteRow({
    required this.friend,
    required this.invited,
    required this.busy,
    required this.onInvite,
  });

  final FriendPerson friend;
  final bool invited;
  final bool busy;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return ConstrainedBox(
      key: Key('invite-row-${friend.userId}'),
      constraints: const BoxConstraints(minHeight: 56),
      child: Container(
        padding: EdgeInsetsDirectional.symmetric(vertical: tokens.spacing.sm),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: colors.cardBorder.withValues(alpha: .5)),
          ),
        ),
        child: Row(
          children: [
            FriendPersonAvatar(person: friend),
            SizedBox(width: tokens.spacing.md),
            Expanded(
              child: Text(
                friend.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge!.copyWith(
                  color: colors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(width: tokens.spacing.sm),
            SizedBox(
              width: 120,
              child: GameButton(
                key: Key('invite-button-${friend.userId}'),
                label: invited
                    ? l10n.inviteFriendInvited
                    : l10n.inviteFriendAction,
                size: GameButtonSize.md,
                variant: invited
                    ? GameButtonVariant.secondary
                    : GameButtonVariant.primary,
                isLoading: busy,
                onPressed: invited || busy ? null : onInvite,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
