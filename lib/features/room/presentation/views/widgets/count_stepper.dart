import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// A label with a - / + stepper. Screen readers hear [label] and
/// [semanticValue] and can increase / decrease it.
class CountStepper extends StatelessWidget {
  const CountStepper({
    super.key,
    required this.keyPrefix,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    required this.semanticValue,
    this.enabled = true,
    this.showLabel = true,
  });

  /// Keys of the parts: `$keyPrefix-decrease`, `-increase` and `-value`.
  final String keyPrefix;
  final String label;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  /// What the value means for a screen reader, for example "5 rounds".
  final String semanticValue;
  final bool enabled;

  /// False where a title above already says it. Screen readers still hear it.
  final bool showLabel;

  static const double buttonSize = 48;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final canDecrease = enabled && value > min;
    final canIncrease = enabled && value < max;

    return Semantics(
      container: true,
      label: label,
      value: semanticValue,
      increasedValue: canIncrease ? '${value + 1}' : null,
      decreasedValue: canDecrease ? '${value - 1}' : null,
      onIncrease: canIncrease ? () => onChanged(value + 1) : null,
      onDecrease: canDecrease ? () => onChanged(value - 1) : null,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.spacing.md,
          vertical: tokens.spacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(tokens.radius.md),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showLabel)
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.titleLarge!.copyWith(
                      fontSize: 16,
                      color: colors.textPrimary,
                    ),
                  ),
                ),
              ),
            _StepButton(
              key: Key('$keyPrefix-decrease'),
              icon: Icons.remove_rounded,
              tooltip: context.l10n.stepperDecrease,
              onPressed: canDecrease ? () => onChanged(value - 1) : null,
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 40),
              child: ExcludeSemantics(
                child: Text(
                  '$value',
                  key: Key('$keyPrefix-value'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                    fontSize: 22,
                    color: colors.textPrimary,
                  ),
                ),
              ),
            ),
            _StepButton(
              key: Key('$keyPrefix-increase'),
              icon: Icons.add_rounded,
              tooltip: context.l10n.stepperIncrease,
              onPressed: canIncrease ? () => onChanged(value + 1) : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final enabled = onPressed != null;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: enabled,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: Material(
          color: enabled ? tokens.primaryFace : tokens.disabledFace,
          borderRadius: BorderRadius.circular(tokens.radius.sm + 3),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onPressed,
            child: SizedBox(
              width: CountStepper.buttonSize,
              height: CountStepper.buttonSize,
              child: Icon(
                icon,
                size: 24,
                color: enabled ? tokens.primaryOn : tokens.disabledOn,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
