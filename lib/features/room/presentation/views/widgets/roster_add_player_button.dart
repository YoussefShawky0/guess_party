import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The "Add player" button under the roster rows: a dashed outline.
class RosterAddPlayerButton extends StatelessWidget {
  const RosterAddPlayerButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final color = onPressed == null
        ? colors.textMuted.withValues(alpha: 0.4)
        : colors.textMuted;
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
        child: CustomPaint(
          painter: _DashedOutline(color: color, radius: tokens.radius.md),
          child: Container(
            constraints: const BoxConstraints(minHeight: 52),
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: color),
                SizedBox(width: tokens.spacing.xs),
                Flexible(
                  child: Text(
                    context.l10n.rosterAddPlayer,
                    style: Theme.of(context).textTheme.labelLarge!.copyWith(
                      color: color,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashedOutline extends CustomPainter {
  const _DashedOutline({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const _dash = 7.0;
  static const _gap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final outline = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          (Offset.zero & size).deflate(1),
          Radius.circular(radius),
        ),
      );
    for (final PathMetric metric in outline.computeMetrics()) {
      for (var at = 0.0; at < metric.length; at += _dash + _gap) {
        canvas.drawPath(metric.extractPath(at, at + _dash), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedOutline old) =>
      old.color != color || old.radius != radius;
}
