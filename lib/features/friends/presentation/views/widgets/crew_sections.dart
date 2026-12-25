part of '../friends_view.dart';

class _LoadError extends StatelessWidget {
  const _LoadError({required this.code});

  final AppErrorCode code;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              localizedErrorMessage(context.l10n, code),
              key: const Key('friends-load-error'),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 16),
            GameButton(
              key: const Key('friends-retry'),
              label: context.l10n.retry,
              size: GameButtonSize.md,
              onPressed: () => context.read<FriendsCubit>().load(),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      key: const Key('friends-empty'),
      children: [
        Image.asset(
          'assets/images/crew/group.png',
          height: 92,
          excludeFromSemantics: true,
        ),
        const SizedBox(height: 12),
        Text(
          context.l10n.friendsEmptyTitle,
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.l10n.friendsEmptyBody,
          textAlign: TextAlign.center,
          style: softText(context, size: 13),
        ),
      ],
    );
  }
}

class _GuestNudge extends StatelessWidget {
  const _GuestNudge();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      key: const Key('friends-guest-nudge'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.friendsGuestNudge,
            style: softText(context, size: 13),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('friends-guest-upgrade'),
            onPressed: () => context.push(AppRoutes.accountUpgrade),
            icon: const FeatureIcon(GameFeature.shield, size: 20),
            label: Text(context.l10n.secureAccount),
          ),
        ],
      ),
    );
  }
}

/// Collapsed by default: blocked people are rarely needed.
class _BlockedSection extends StatelessWidget {
  const _BlockedSection({
    required this.people,
    required this.busy,
    required this.onUnblock,
  });

  final List<FriendPerson> people;
  final Set<String> busy;
  final ValueChanged<FriendPerson> onUnblock;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 16),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('friends-blocked-section'),
          initiallyExpanded: false,
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsetsDirectional.only(bottom: 8),
          iconColor: colors.textSecondary,
          collapsedIconColor: colors.textSecondary,
          title: Text(
            '${context.l10n.friendsBlockedTitle} (${people.length})',
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              color: colors.textPrimary,
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            for (final p in people)
              TextActionRow(
                key: ValueKey('blocked-${p.userId}'),
                rowKey: Key('blocked-row-${p.userId}'),
                person: p,
                actionLabel: context.l10n.friendUnblock,
                actionKey: Key('blocked-unblock-${p.userId}'),
                busy: busy.contains(p.userId),
                onAction: () => onUnblock(p),
              ),
          ],
        ),
      ),
    );
  }
}
