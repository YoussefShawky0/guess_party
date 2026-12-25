import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'all_categories_sheet.dart';
import 'category_catalog.dart';
import 'category_strip.dart';
import 'category_table_scene.dart';
import 'create_room_draft.dart';
import 'create_room_form.dart';
import 'create_room_setup_loading.dart';
import 'create_room_top_bar.dart';
import 'mode_switch.dart';
import 'setup_tiles.dart';
import 'setup_value_sheets.dart';

/// Step 1 of the Create Room form, for both modes: the table with the
/// category, the strip, the mode and the small setup tiles. It shows the same
/// layout, with placeholders, while the saved setup loads. The back button
/// stays over the scene while the rest scrolls.
class CreateRoomStepOne extends StatelessWidget {
  const CreateRoomStepOne({
    super.key,
    required this.form,
    required this.isRematch,
    required this.enabled,
    required this.onBack,
    required this.onRetryCategories,
    required this.failureMessage,
  });

  final CreateRoomForm form;
  final bool isRematch;

  /// False while the room is being created.
  final bool enabled;
  final VoidCallback onBack;
  final VoidCallback onRetryCategories;

  /// Why the category list failed to load.
  final String? failureMessage;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ready = form.setupReady;
    // The status bar is drawn behind: counted here and nowhere else.
    final topInset = MediaQuery.viewPaddingOf(context).top;
    final status = ready ? form.categoriesStatus : CategoriesStatus.loading;
    final choices = status == CategoriesStatus.ready
        ? categoryChoices(l10n, form.categories)
        : const <CategoryChoice>[];
    final categoriesEnabled = ready && enabled;

    void showAll() {
      if (!categoriesEnabled || status != CategoriesStatus.ready) return;
      unawaited(
        showAllCategories(
          context,
          choices: choices,
          selected: form.category,
          onSelected: form.setCategory,
        ),
      );
    }

    // The top bar is painted after the page but must be read before it, also
    // when the screen reads right to left.
    return Stack(
      children: [
        Semantics(
          container: true,
          sortKey: const OrdinalSortKey(1),
          child: SingleChildScrollView(
            key: const ValueKey('create-room-step-1'),
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AnnotatedRegion<SystemUiOverlayStyle>(
                  value: SystemUiOverlayStyle.light,
                  child: CategoryTableScene(
                    status: status,
                    choices: choices,
                    selected: form.category,
                    onSelected: form.setCategory,
                    onShowAll: showAll,
                    onRetry: onRetryCategories,
                    failureMessage: failureMessage,
                    topInset: topInset,
                    enabled: categoriesEnabled,
                  ),
                ),
                const SizedBox(height: 14),
                CategoryStrip(
                  status: status,
                  choices: choices,
                  selected: form.category,
                  onSelected: form.setCategory,
                  enabled: categoriesEnabled,
                ),
                const SizedBox(height: 14),
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: ready ? _settings(context) : _loading(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        PositionedDirectional(
          start: 16,
          top: topInset + 8,
          child: Semantics(
            container: true,
            sortKey: const OrdinalSortKey(0),
            child: CreateRoomTopBar(
              title: isRematch ? l10n.playAgain : null,
              onBack: onBack,
            ),
          ),
        ),
      ],
    );
  }

  Widget _loading(BuildContext context) {
    return CreateRoomSetupLoading(
      specs: _specs(context, CreateRoomDraft(), online: true),
    );
  }

  Widget _settings(BuildContext context) {
    final l10n = context.l10n;
    final isOnline = form.mode == GameConstants.gameModeOnline;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeSwitch(
          selectedMode: form.mode,
          enabled: enabled && !isRematch,
          onChanged: form.setMode,
        ),
        Padding(
          padding: modeHintPadding,
          child: Text(
            isOnline ? l10n.modeOnlineHint : l10n.modeSharedHint,
            key: isOnline
                ? const Key('online-mode-hint')
                : const Key('shared-device-connectivity-notice'),
            style: softText(context),
          ),
        ),
        const SizedBox(height: modeHintGap),
        SetupTileRow(
          specs: _specs(context, form.draft, online: isOnline, tappable: true),
        ),
      ],
    );
  }

  List<SetupTileSpec> _specs(
    BuildContext context,
    CreateRoomDraft draft, {
    required bool online,
    bool tappable = false,
  }) {
    final l10n = context.l10n;
    VoidCallback? open(Future<void> Function(BuildContext, CreateRoomForm) f) =>
        tappable && enabled ? () => unawaited(f(context, form)) : null;

    final hintMinutes = {
      for (final s in RoomSetupLimits.hintSecondsOptions) s ~/ 60,
      draft.hintSeconds ~/ 60,
    };
    return [
      SetupTileSpec(
        id: 'setup-rounds',
        label: l10n.createRoundsTile,
        value: '${draft.rounds}',
        possible: [
          for (
            var n = RoomSetupLimits.minRounds;
            n <= RoomSetupLimits.maxRounds;
            n++
          )
            '$n',
        ],
        onTap: open(showRoundsSheet),
      ),
      SetupTileSpec(
        id: 'setup-hint-time',
        label: l10n.createHintTile,
        value: l10n.hintTimeChip(draft.hintSeconds ~/ 60),
        spokenValue: l10n.hintTimeFull(draft.hintSeconds ~/ 60),
        possible: hintMinutes.map(l10n.hintTimeChip).toList(),
        onTap: open(showHintTimeSheet),
      ),
      if (online)
        SetupTileSpec(
          id: 'setup-players',
          label: l10n.createPlayersTile,
          value: l10n.createUpTo(draft.maxPlayers),
          possible: [
            for (
              var n = RoomSetupLimits.minPlayers;
              n <= RoomSetupLimits.maxPlayers;
              n++
            )
              l10n.createUpTo(n),
          ],
          onTap: open(showPlayersSheet),
        ),
    ];
  }
}
