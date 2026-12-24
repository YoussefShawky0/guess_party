import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Four equal chips: how long the hints phase of a round lasts. This is the
/// room's `roundDuration`.
class HintTimeChips extends StatelessWidget {
  const HintTimeChips({
    super.key,
    required this.selectedSeconds,
    required this.onChanged,
    this.enabled = true,
  });

  final int selectedSeconds;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final l10n = context.l10n;

    return Row(
      children: [
        for (final seconds in RoomSetupLimits.hintSecondsOptions) ...[
          if (seconds != RoomSetupLimits.hintSecondsOptions.first)
            SizedBox(width: tokens.spacing.sm),
          Expanded(
            child: _chip(
              context,
              seconds: seconds,
              selected: selectedSeconds == seconds,
              label: l10n.hintTimeChip(seconds ~/ 60),
              semanticLabel: l10n.hintTimeFull(seconds ~/ 60),
              colors: colors,
              tokens: tokens,
            ),
          ),
        ],
      ],
    );
  }

  Widget _chip(
    BuildContext context, {
    required int seconds,
    required bool selected,
    required String label,
    required String semanticLabel,
    required AppColorsTheme colors,
    required GameTokens tokens,
  }) {
    void choose() => onChanged(seconds);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: enabled,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: enabled ? choose : null,
      child: Material(
        color: selected ? tokens.primaryFace : colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.sm + 3),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('hint-chip-$seconds'),
          onTap: enabled ? choose : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: selected ? tokens.primaryOn : colors.textPrimary,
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
