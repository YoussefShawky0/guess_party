import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/l10n/l10n.dart';

enum FriendMenuAction { remove, block }

class _PersonRow extends StatelessWidget {
  const _PersonRow({
    required this.person,
    required this.rowKey,
    required this.trailing,
    this.onOpen,
    this.divided = true,
    this.avatarSize = 48,
  });

  final FriendPerson person;
  final Key rowKey;
  final Widget trailing;
  final VoidCallback? onOpen;
  final bool divided;
  final double avatarSize;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final avatarAndName = Row(
      children: [
        FriendPersonAvatar(person: person, size: avatarSize),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            person.displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              color: colors.textPrimary,
              fontSize: 16,
              fontVariations: const [FontVariation('wght', 600)],
            ),
          ),
        ),
      ],
    );
    final identity = onOpen == null
        ? avatarAndName
        : Semantics(
            button: true,
            label: context.l10n.friendHistoryOpenLabel(person.displayName),
            excludeSemantics: true,
            onTap: onOpen,
            child: InkWell(onTap: onOpen, child: avatarAndName),
          );
    return Container(
      key: rowKey,
      padding: const EdgeInsetsDirectional.fromSTEB(2, 9, 0, 9),
      decoration: BoxDecoration(
        border: divided
            ? Border(
                top: BorderSide(color: colors.cardBorder.withValues(alpha: .5)),
              )
            : null,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final largeText = MediaQuery.textScalerOf(context).scale(16) > 24;
          if (largeText && constraints.maxWidth < 300) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                identity,
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: trailing,
                ),
              ],
            );
          }
          return Row(
            children: [
              Expanded(child: identity),
              const SizedBox(width: 4),
              trailing,
            ],
          );
        },
      ),
    );
  }
}

/// Remove / Block menu; 48 px target with the person's name in its label.
class _PersonMenu extends StatelessWidget {
  const _PersonMenu({
    required this.person,
    required this.enabled,
    required this.onSelected,
    required this.includeRemove,
  });

  final FriendPerson person;
  final bool enabled;
  final bool includeRemove;
  final ValueChanged<FriendMenuAction> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return PopupMenuButton<FriendMenuAction>(
      key: Key('friend-menu-${person.userId}'),
      tooltip: l10n.friendMenuTooltip(person.displayName),
      enabled: enabled,
      padding: EdgeInsets.zero,
      icon: Icon(Icons.more_vert, color: AppColors.of(context).textSecondary),
      onSelected: onSelected,
      itemBuilder: (_) => [
        if (includeRemove)
          PopupMenuItem(
            value: FriendMenuAction.remove,
            child: Text(l10n.friendRemove),
          ),
        PopupMenuItem(
          value: FriendMenuAction.block,
          child: Text(l10n.friendBlock),
        ),
      ],
    );
  }
}

class FriendRow extends StatelessWidget {
  const FriendRow({
    super.key,
    required this.person,
    required this.busy,
    required this.onMenu,
    required this.onOpen,
    this.divided = true,
  });

  final FriendPerson person;
  final bool busy;
  final ValueChanged<FriendMenuAction> onMenu;

  final bool divided;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return _PersonRow(
      rowKey: Key('friend-row-${person.userId}'),
      person: person,
      divided: divided,
      onOpen: onOpen,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            key: Key('friend-record-${person.userId}'),
            onPressed: onOpen,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textPrimary,
              minimumSize: const Size(44, 28),
              padding: const EdgeInsetsDirectional.symmetric(horizontal: 13),
              visualDensity: VisualDensity.standard,
              tapTargetSize: MaterialTapTargetSize.padded,
              textStyle: Theme.of(
                context,
              ).textTheme.labelLarge!.copyWith(fontSize: 14),
              backgroundColor: AppColors.buttonSecondary,
            ),
            child: Text(context.l10n.friendHistoryRecord),
          ),
          SizedBox.square(
            dimension: 48,
            child: _PersonMenu(
              person: person,
              enabled: !busy,
              includeRemove: true,
              onSelected: onMenu,
            ),
          ),
        ],
      ),
    );
  }
}

class IncomingRequestRow extends StatelessWidget {
  const IncomingRequestRow({
    super.key,
    required this.person,
    required this.busy,
    required this.onAccept,
    required this.onDecline,
    required this.onBlock,
  });

  final FriendPerson person;
  final bool busy;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final VoidCallback onBlock;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _PersonRow(
      rowKey: Key('incoming-row-${person.userId}'),
      person: person,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            key: Key('incoming-accept-${person.userId}'),
            onPressed: busy ? null : onAccept,
            child: Text(l10n.friendAccept),
          ),
          TextButton(
            key: Key('incoming-decline-${person.userId}'),
            onPressed: busy ? null : onDecline,
            child: Text(l10n.friendDecline),
          ),
          SizedBox.square(
            dimension: 48,
            child: _PersonMenu(
              person: person,
              enabled: !busy,
              includeRemove: false,
              onSelected: (_) => onBlock(),
            ),
          ),
        ],
      ),
    );
  }
}

/// A row with a single text action: Cancel (sent) or Unblock (blocked).
class TextActionRow extends StatelessWidget {
  const TextActionRow({
    super.key,
    required this.rowKey,
    required this.person,
    required this.actionLabel,
    required this.actionKey,
    required this.busy,
    required this.onAction,
  });

  final Key rowKey;
  final FriendPerson person;
  final String actionLabel;
  final Key actionKey;
  final bool busy;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) => _PersonRow(
    rowKey: rowKey,
    avatarSize: 36,
    person: person,
    trailing: TextButton(
      key: actionKey,
      onPressed: busy ? null : onAction,
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      child: Text(actionLabel),
    ),
  );
}
