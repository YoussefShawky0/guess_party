import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'category_picker.dart';
import 'count_stepper.dart';
import 'hint_time_chips.dart';
import 'mode_switch.dart';

/// Step 1 of the Create Room form, for both modes: mode, category, rounds,
/// hint time and (online only) more settings.
class CreateRoomStepOne extends StatelessWidget {
  const CreateRoomStepOne({
    super.key,
    required this.mode,
    required this.modeLocked,
    required this.onModeChanged,
    required this.categoriesStatus,
    required this.categories,
    required this.category,
    required this.onCategory,
    required this.onRetryCategories,
    required this.categoriesFailure,
    required this.rounds,
    required this.onRounds,
    required this.hintSeconds,
    required this.onHintSeconds,
    required this.maxPlayers,
    required this.onMaxPlayers,
    required this.moreOpen,
    required this.onToggleMore,
    required this.enabled,
  });

  final String mode;
  final bool modeLocked;
  final ValueChanged<String> onModeChanged;

  final CategoriesStatus categoriesStatus;
  final Map<String, RoomCategory> categories;
  final String? category;
  final ValueChanged<String?> onCategory;
  final VoidCallback onRetryCategories;
  final String? categoriesFailure;

  final int rounds;
  final ValueChanged<int> onRounds;
  final int hintSeconds;
  final ValueChanged<int> onHintSeconds;
  final int maxPlayers;
  final ValueChanged<int> onMaxPlayers;
  final bool moreOpen;
  final VoidCallback onToggleMore;

  /// False while the room is being created.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final isOnline = mode == GameConstants.gameModeOnline;
    final gap = SizedBox(height: tokens.spacing.xl - 4);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ModeSwitch(
          selectedMode: mode,
          enabled: enabled && !modeLocked,
          onChanged: onModeChanged,
        ),
        Padding(
          padding: EdgeInsets.symmetric(
            horizontal: tokens.spacing.xs,
            vertical: tokens.spacing.sm,
          ),
          child: Text(
            isOnline ? l10n.modeOnlineHint : l10n.modeSharedHint,
            key: isOnline
                ? const Key('online-mode-hint')
                : const Key('shared-device-connectivity-notice'),
            style: softText(context),
          ),
        ),
        gap,
        CategoryPicker(
          status: categoriesStatus,
          categories: categories,
          selected: category,
          onSelected: onCategory,
          onRetry: onRetryCategories,
          failureMessage: categoriesFailure,
          enabled: enabled,
        ),
        gap,
        CountStepper(
          keyPrefix: 'rounds',
          label: l10n.numberOfRounds,
          value: rounds,
          min: RoomSetupLimits.minRounds,
          max: RoomSetupLimits.maxRounds,
          onChanged: onRounds,
          semanticValue: l10n.roundCount(rounds),
          enabled: enabled,
        ),
        gap,
        Padding(
          padding: EdgeInsets.only(bottom: tokens.spacing.sm),
          child: Text(
            l10n.hintTimeTitle,
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
        ),
        HintTimeChips(
          selectedSeconds: hintSeconds,
          onChanged: onHintSeconds,
          enabled: enabled,
        ),
        if (isOnline) ...[
          SizedBox(height: tokens.spacing.md),
          _MoreSettings(
            open: moreOpen,
            onToggle: onToggleMore,
            enabled: enabled,
            child: CountStepper(
              keyPrefix: 'max-players',
              label: l10n.maxPlayers,
              value: maxPlayers,
              min: RoomSetupLimits.minPlayers,
              max: RoomSetupLimits.maxPlayers,
              onChanged: onMaxPlayers,
              semanticValue: l10n.playerCount(maxPlayers),
              enabled: enabled,
            ),
          ),
        ],
      ],
    );
  }
}

class _MoreSettings extends StatelessWidget {
  const _MoreSettings({
    required this.open,
    required this.onToggle,
    required this.enabled,
    required this.child,
  });

  final bool open;
  final VoidCallback onToggle;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          button: true,
          expanded: open,
          enabled: enabled,
          label: context.l10n.moreSettings,
          excludeSemantics: true,
          onTap: enabled ? onToggle : null,
          child: InkWell(
            key: const Key('more-settings-toggle'),
            onTap: enabled ? onToggle : null,
            borderRadius: BorderRadius.circular(tokens.radius.sm),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      context.l10n.moreSettings,
                      style: Theme.of(context).textTheme.labelLarge!.copyWith(
                        fontSize: 15,
                        color: colors.textSecondary,
                      ),
                    ),
                  ),
                  Icon(
                    open
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: colors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ),
        if (open) child,
      ],
    );
  }
}
