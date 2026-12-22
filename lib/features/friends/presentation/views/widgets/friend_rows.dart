import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

enum FriendMenuAction { remove, block }

/// Shared card shell for a person: avatar, ellipsized name, [trailing].
class _PersonCard extends StatelessWidget {
  const _PersonCard({
    required this.person,
    required this.cardKey,
    this.trailing,
    this.bottom,
  });

  final FriendPerson person;
  final Key cardKey;
  final Widget? trailing;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return Container(
      key: cardKey,
      margin: EdgeInsetsDirectional.only(bottom: tokens.spacing.sm),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: tokens.spacing.md,
        vertical: tokens.spacing.xs,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 56),
            child: Row(
              children: [
                FriendPersonAvatar(person: person),
                SizedBox(width: tokens.spacing.md),
                Expanded(
                  child: Text(
                    person.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (trailing != null) trailing!,
              ],
            ),
          ),
          if (bottom != null) bottom!,
        ],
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
  });

  final FriendPerson person;
  final bool busy;
  final ValueChanged<FriendMenuAction> onMenu;

  @override
  Widget build(BuildContext context) => _PersonCard(
    cardKey: Key('friend-row-${person.userId}'),
    person: person,
    trailing: _PersonMenu(
      person: person,
      enabled: !busy,
      includeRemove: true,
      onSelected: onMenu,
    ),
  );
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
    final tokens = GameTokens.of(context);
    return _PersonCard(
      cardKey: Key('incoming-row-${person.userId}'),
      person: person,
      trailing: _PersonMenu(
        person: person,
        enabled: !busy,
        includeRemove: false,
        onSelected: (_) => onBlock(),
      ),
      bottom: Padding(
        padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.sm),
        child: Row(
          children: [
            Expanded(
              child: GameButton(
                key: Key('incoming-accept-${person.userId}'),
                label: l10n.friendAccept,
                size: GameButtonSize.md,
                onPressed: busy ? null : onAccept,
              ),
            ),
            SizedBox(width: tokens.spacing.sm),
            Expanded(
              child: GameButton(
                key: Key('incoming-decline-${person.userId}'),
                variant: GameButtonVariant.secondary,
                label: l10n.friendDecline,
                size: GameButtonSize.md,
                onPressed: busy ? null : onDecline,
              ),
            ),
          ],
        ),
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
  Widget build(BuildContext context) => _PersonCard(
    cardKey: rowKey,
    person: person,
    trailing: TextButton(
      key: actionKey,
      onPressed: busy ? null : onAction,
      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
      child: Text(actionLabel),
    ),
  );
}
