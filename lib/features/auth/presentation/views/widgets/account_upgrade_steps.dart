import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Two nodes (email, password) joined by a bar. [step] is 1 or 2.
/// Current: filled with its number and bold label. Done: green with a check.
/// Upcoming: outlined with its number. Read as one phrase by a screen reader.
///
/// The circles and the bar are one row; the labels sit in a second row, each
/// with half the width, so a long label wraps instead of overflowing.
class AccountUpgradeStepIndicator extends StatelessWidget {
  const AccountUpgradeStepIndicator({super.key, required this.step})
    : assert(step == 1 || step == 2);

  final int step;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Semantics(
      container: true,
      label: l10n.secureStepProgress(step),
      child: ExcludeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _Circle(index: 1, step: step),
                Expanded(
                  child: Padding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: tokens.spacing.sm,
                    ),
                    child: Container(
                      key: const Key('account-upgrade-step-bar'),
                      height: 4,
                      decoration: BoxDecoration(
                        color: step > 1 ? AppColors.success : colors.cardBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                ),
                _Circle(index: 2, step: step),
              ],
            ),
            SizedBox(height: tokens.spacing.xs),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _Label(
                    index: 1,
                    step: step,
                    text: l10n.secureStepEmail,
                    align: TextAlign.start,
                  ),
                ),
                SizedBox(width: tokens.spacing.sm),
                Expanded(
                  child: _Label(
                    index: 2,
                    step: step,
                    text: l10n.secureStepPassword,
                    align: TextAlign.end,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.index, required this.step});

  final int index;
  final int step;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final done = index < step;
    final current = index == step;
    final Color on = done ? AppColors.textDark : tokens.primaryOn;

    return Container(
      key: Key('account-upgrade-step-$index'),
      width: 32,
      height: 32,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: done
            ? AppColors.success
            : current
            ? tokens.primaryFace
            : Colors.transparent,
        shape: BoxShape.circle,
        border: done || current
            ? null
            : Border.all(color: colors.textSecondary, width: 2),
      ),
      child: done
          ? Icon(Icons.check, size: 20, color: on)
          : Text(
              '$index',
              style: TextStyle(
                color: current ? on : colors.textSecondary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                height: 1,
              ),
            ),
    );
  }
}

class _Label extends StatelessWidget {
  const _Label({
    required this.index,
    required this.step,
    required this.text,
    required this.align,
  });

  final int index;
  final int step;
  final String text;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final active = index <= step;
    return Text(
      text,
      textAlign: align,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        color: active ? colors.textPrimary : colors.textSecondary,
        fontSize: 14,
        fontWeight: index == step ? FontWeight.w800 : FontWeight.w500,
      ),
    );
  }
}
