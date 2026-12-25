import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'roster_controller.dart';
import 'roster_remove_button.dart';

/// One seat of the roster: avatar, name field, remove button and the name issue.
class RosterRowTile extends StatelessWidget {
  const RosterRowTile({
    super.key,
    required this.index,
    required this.row,
    required this.isLast,
    required this.issue,
    required this.enabled,
    required this.canRemove,
    required this.onAvatar,
    required this.onRemove,
    required this.onSubmitted,
  });

  final int index;
  final RosterRow row;
  final bool isLast;
  final LocalNameIssue? issue;
  final bool enabled;
  final bool canRemove;
  final VoidCallback onAvatar;
  final VoidCallback onRemove;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final number = index + 1;
    final error = Theme.of(context).colorScheme.error;
    final message = switch (issue) {
      LocalNameIssue.tooShort => l10n.rosterNameTooShort,
      LocalNameIssue.tooLong => l10n.rosterNameTooLong,
      LocalNameIssue.duplicate => l10n.rosterNameDuplicate,
      null => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListenableBuilder(
          listenable: Listenable.merge([row.focusNode, row.controller]),
          builder: (context, _) {
            final focused = row.focusNode.hasFocus;
            return Container(
              padding: EdgeInsetsDirectional.only(
                start: tokens.spacing.sm,
                end: tokens.spacing.xs,
              ),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: BorderRadius.circular(tokens.radius.md),
                border: Border.all(
                  color: message != null
                      ? error
                      : focused
                      ? tokens.reward.gold
                      : Colors.transparent,
                  width: 2,
                ),
              ),
              child: Row(
                children: [
                  Semantics(
                    button: true,
                    label: l10n.changeAvatar,
                    excludeSemantics: true,
                    onTap: enabled ? onAvatar : null,
                    child: GestureDetector(
                      key: Key('local-avatar-$index'),
                      behavior: HitTestBehavior.opaque,
                      onTap: enabled ? onAvatar : null,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: PlayerAvatar(
                          name: row.name,
                          size: 40,
                          avatarId: row.avatarId,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: tokens.spacing.sm),
                  Expanded(
                    child: TextField(
                      key: Key('roster-field-$index'),
                      controller: row.controller,
                      focusNode: row.focusNode,
                      enabled: enabled,
                      textInputAction: isLast
                          ? TextInputAction.done
                          : TextInputAction.next,
                      onEditingComplete: onSubmitted,
                      textCapitalization: TextCapitalization.words,
                      scrollPadding: const EdgeInsets.only(bottom: 24),
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                        fontSize: 16,
                        color: colors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.rosterNameHint(number),
                        hintStyle: softText(
                          context,
                          size: 16,
                          color: colors.textSecondary.withValues(alpha: 0.7),
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        disabledBorder: InputBorder.none,
                        filled: false,
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                      ),
                    ),
                  ),
                  RosterRemoveButton(
                    key: Key('roster-remove-$index'),
                    tooltip: canRemove
                        ? l10n.rosterRemovePlayer(number)
                        : l10n.rosterClearPlayer(number),
                    onPressed: enabled && (canRemove || row.name.isNotEmpty)
                        ? onRemove
                        : null,
                  ),
                ],
              ),
            );
          },
        ),
        if (message != null)
          Padding(
            padding: EdgeInsetsDirectional.only(
              start: tokens.spacing.md,
              top: tokens.spacing.xs,
            ),
            child: Text(
              message,
              key: Key('roster-error-$index'),
              style: softText(context, color: error),
            ),
          ),
      ],
    );
  }
}
