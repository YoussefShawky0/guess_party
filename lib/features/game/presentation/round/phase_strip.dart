import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'talk_table/talk_caption.dart';

/// The four steps of a round, with the current one marked: done is green with
/// a tick, now is gold with a soft ring, later is dim. [step] is 1 to 4.
///
/// Built in reading order: the [Row] runs right to left in Arabic by itself.
class PhaseStrip extends StatelessWidget {
  const PhaseStrip({super.key, required this.step});

  static const int steps = 4;
  static const double _dot = 28;

  final int step;

  static const double _labelSize = 12;

  /// Its height: screens that budget their own height need it up front.
  static double heightOf(BuildContext context) =>
      _dot +
      6 +
      GameTokens.of(context).spacing.xs +
      measureTextHeight(
        context,
        context.l10n.phaseStepWord,
        const TextStyle(fontSize: _labelSize),
        double.infinity,
      );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = [
      l10n.phaseStepWord,
      l10n.phaseStepTalk,
      l10n.phaseStepVote,
      l10n.phaseStepResult,
    ];
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: l10n.phaseStepLabel(step, steps, names[step - 1]),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 1; i <= steps; i++)
            Expanded(
              child: _Step(number: i, step: step, name: names[i - 1]),
            ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({required this.number, required this.step, required this.name});

  final int number;
  final int step;
  final String name;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    final done = number < step;
    final now = number == step;
    // The line on a side is green when it joins two steps that are reached.
    final before = number <= step ? AppColors.success : _dim;
    final after = number < step ? AppColors.success : _dim;
    return Column(
      children: [
        SizedBox(
          height: PhaseStrip._dot + 6,
          child: Row(
            children: [
              Expanded(
                child: number == 1 ? const SizedBox() : _Line(color: before),
              ),
              _Dot(number: number, done: done, now: now),
              Expanded(
                child: number == PhaseStrip.steps
                    ? const SizedBox()
                    : _Line(color: after),
              ),
            ],
          ),
        ),
        SizedBox(height: spacing.xs),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              name,
              maxLines: 1,
              style: TextStyle(
                fontSize: PhaseStrip._labelSize,
                fontWeight: now ? FontWeight.w800 : FontWeight.w500,
                color: Colors.white.withValues(alpha: now ? 1 : 0.65),
              ),
            ),
          ),
        ),
      ],
    );
  }

  static final Color _dim = AppColors.background.withValues(alpha: 0.45);
}

class _Line extends StatelessWidget {
  const _Line({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) => Container(height: 3, color: color);
}

class _Dot extends StatelessWidget {
  const _Dot({required this.number, required this.done, required this.now});

  final int number;
  final bool done;
  final bool now;

  @override
  Widget build(BuildContext context) {
    final face = done
        ? AppColors.success
        : now
        ? AppColors.rewardGold
        : AppColors.background.withValues(alpha: 0.45);
    return Container(
      width: PhaseStrip._dot + 6,
      height: PhaseStrip._dot + 6,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          width: 3,
          color: now
              ? AppColors.rewardGold.withValues(alpha: 0.4)
              : Colors.transparent,
        ),
      ),
      child: Container(
        width: PhaseStrip._dot,
        height: PhaseStrip._dot,
        alignment: Alignment.center,
        decoration: BoxDecoration(shape: BoxShape.circle, color: face),
        child: done
            ? const Icon(Icons.check, size: 18, color: Colors.white)
            : Padding(
                padding: const EdgeInsets.all(4),
                child: FittedBox(
                  child: Text(
                    '$number',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: now
                          ? AppColors.background
                          : Colors.white.withValues(alpha: 0.65),
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}
