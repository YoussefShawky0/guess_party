import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/store/presentation/avatar_sheet_dependencies.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_sheet.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import 'roster_controller.dart';

/// Step 2 of a Shared-Device room: who is playing. The rows live in
/// [roster]; this widget only shows them.
class RosterStep extends StatefulWidget {
  const RosterStep({
    super.key,
    required this.roster,
    required this.check,
    required this.storeService,
    this.analytics,
    this.enabled = true,
  });

  final RosterController roster;

  /// The verdict for [RosterController.allNames], one issue per row.
  final LocalRosterCheck check;

  /// What this phone owns. Packs bought here work for every seat; defaults
  /// stay free. Read when a picker opens, so a fresh purchase counts.
  final StoreService storeService;

  /// Null: the app-wide one.
  final AnalyticsService? analytics;

  /// False while the room is being created.
  final bool enabled;

  @override
  State<RosterStep> createState() => _RosterStepState();
}

class _RosterStepState extends State<RosterStep> {
  RosterController get _roster => widget.roster;

  Future<void> _pickAvatar(RosterRow row) async {
    final store = widget.storeService.current;
    final picked = await showAvatarPicker(
      context,
      selectedId: row.avatarId,
      canUse: store.canUseAvatar,
      storeAvailable: store.availability != StoreAvailability.unavailable,
    );
    if (!mounted || picked == null) return;
    switch (picked) {
      case AvatarPickerLocked(:final id):
        await _openLockedSheet(row, id);
      case AvatarPicked(:final id):
        _roster.setAvatar(row, id);
    }
  }

  /// The same sheet as the profile's, without the trial: a table seat only
  /// ever uses packs this phone owns.
  Future<void> _openLockedSheet(RosterRow row, String avatarId) async {
    final router = GoRouter.of(context);
    final atOpen = row.avatarId;
    final outcome = await showLockedAvatarSheet(
      context,
      avatarId: avatarId,
      storeService: widget.storeService,
      analytics: widget.analytics ?? resolveAnalyticsService(),
    );
    if (!mounted || outcome == null) return;
    switch (outcome) {
      case LockedAvatarOutcome.openStore:
        // push, not go: this form keeps every name typed so far.
        await router.push<void>(
          AppRoutes.store,
          extra: StoreSource.avatarPicker,
        );
      case LockedAvatarOutcome.usable:
        // The seat takes it only if it still shows what it showed before.
        if (row.avatarId == atOpen &&
            widget.storeService.current.canUseAvatar(avatarId)) {
          _roster.setAvatar(row, avatarId);
        }
    }
  }

  void _addPlayer() {
    final row = _roster.addRow();
    if (row == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) row.focusNode.requestFocus();
    });
  }

  /// "Next" on the keyboard: the next row, or "Done" on the last one.
  void _submitted(int index) {
    final rows = _roster.rows;
    if (index + 1 < rows.length) {
      rows[index + 1].focusNode.requestFocus();
    } else {
      FocusManager.instance.primaryFocus?.unfocus();
      _roster.markAttempted();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final rows = _roster.rows;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: tokens.spacing.sm),
          child: Text(
            l10n.rosterPlayersHeading,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
        ),
        for (var i = 0; i < rows.length; i++)
          Padding(
            key: ValueKey('roster-row-${rows[i].id}'),
            padding: EdgeInsets.only(bottom: tokens.spacing.sm + 1),
            child: _RosterRowTile(
              index: i,
              row: rows[i],
              isLast: i == rows.length - 1,
              issue: _roster.shownIssue(i, widget.check),
              enabled: widget.enabled,
              canRemove: _roster.canRemove,
              onAvatar: () => _pickAvatar(rows[i]),
              onRemove: () => _roster.removeOrClear(rows[i]),
              onSubmitted: () => _submitted(i),
            ),
          ),
        if (_roster.canAdd)
          _AddPlayerButton(onPressed: widget.enabled ? _addPlayer : null),
      ],
    );
  }
}

class _RosterRowTile extends StatelessWidget {
  const _RosterRowTile({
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
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: colors.textPrimary,
                      ),
                      decoration: InputDecoration(
                        hintText: l10n.rosterNameHint(number),
                        hintStyle: TextStyle(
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
                  _RemoveButton(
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
              style: TextStyle(color: error, fontSize: 13),
            ),
          ),
      ],
    );
  }
}

class _RemoveButton extends StatelessWidget {
  const _RemoveButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              Icons.close_rounded,
              size: 22,
              color: onPressed == null
                  ? colors.textSecondary.withValues(alpha: 0.35)
                  : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

class _AddPlayerButton extends StatelessWidget {
  const _AddPlayerButton({required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final color = colors.textMuted;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: context.l10n.rosterAddPlayer,
      excludeSemantics: true,
      onTap: onPressed,
      child: InkWell(
        key: const Key('roster-add-player'),
        onTap: onPressed,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.radius.md),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: color),
              SizedBox(width: tokens.spacing.xs),
              Flexible(
                child: Text(
                  context.l10n.rosterAddPlayer,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
