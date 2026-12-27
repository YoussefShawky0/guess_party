import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/store/presentation/avatar_sheet_dependencies.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_sheet.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';

import 'roster_add_player_button.dart';
import 'roster_controller.dart';
import 'roster_row_tile.dart';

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
    // Only the first seat is the account's own: other people at the table
    // never wear what the account owns through a season.
    final own = identical(row, _roster.rows.first)
        ? context.read<SeasonCubit?>()?.ownedAvatarIds ?? const <String>[]
        : const <String>[];
    final picked = await showAvatarPicker(
      context,
      selectedId: row.avatarId,
      canUse: (id) => store.canUseAvatar(id) || own.contains(id),
      storeAvailable: store.availability != StoreAvailability.unavailable,
      seasonIds: own,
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
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
        ),
        for (var i = 0; i < rows.length; i++)
          Padding(
            key: ValueKey('roster-row-${rows[i].id}'),
            padding: EdgeInsets.only(bottom: tokens.spacing.sm + 1),
            child: RosterRowTile(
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
          RosterAddPlayerButton(onPressed: widget.enabled ? _addPlayer : null),
      ],
    );
  }
}
