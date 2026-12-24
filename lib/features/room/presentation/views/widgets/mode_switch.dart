import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Online / Shared device as one compact two-way switch.
class ModeSwitch extends StatelessWidget {
  const ModeSwitch({
    super.key,
    required this.selectedMode,
    required this.onChanged,
    this.enabled = true,
  });

  final String selectedMode;
  final ValueChanged<String> onChanged;

  /// False: shown but locked and dimmed (Play Again keeps the old mode).
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final l10n = context.l10n;

    Widget side(String mode, String label) {
      final selected = selectedMode == mode;
      return Expanded(
        child: Semantics(
          button: true,
          selected: selected,
          inMutuallyExclusiveGroup: true,
          label: label,
          excludeSemantics: true,
          onTap: enabled && !selected ? () => onChanged(mode) : null,
          child: GestureDetector(
            key: Key('mode-$mode'),
            behavior: HitTestBehavior.opaque,
            onTap: enabled && !selected ? () => onChanged(mode) : null,
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : tokens.motion.fast,
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: EdgeInsets.symmetric(
                horizontal: tokens.spacing.sm,
                vertical: tokens.spacing.sm,
              ),
              decoration: BoxDecoration(
                color: selected ? tokens.primaryFace : Colors.transparent,
                borderRadius: BorderRadius.circular(tokens.radius.sm + 2),
              ),
              child: Text(
                label,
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
      );
    }

    final switcher = Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            side(GameConstants.gameModeOnline, l10n.modeOnlineLabel),
            side(GameConstants.gameModeLocal, l10n.modeSharedLabel),
          ],
        ),
      ),
    );

    return Semantics(
      container: true,
      label: l10n.gameMode,
      child: enabled
          ? switcher
          : IgnorePointer(child: Opacity(opacity: 0.6, child: switcher)),
    );
  }
}
