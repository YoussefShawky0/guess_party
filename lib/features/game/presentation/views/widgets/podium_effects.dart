import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// A soft fan of light behind the first place, fading out before any edge.
/// A shared first place gets a smaller fan each.
class PodiumRaysPainter extends CustomPainter {
  const PodiumRaysPainter(this.gold, this.columns);

  final Color gold;

  /// Which of the three columns, from the left, hold a first place.
  final List<int> columns;

  static const _rays = 14;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width * (columns.length == 1 ? .5 : .28);
    for (final column in columns) {
      // The middle of the winner's avatar.
      _fan(canvas, Offset(size.width * (column + .5) / 3, 62), radius);
    }
  }

  void _fan(Canvas canvas, Offset origin, double radius) {
    final bounds = Rect.fromCircle(center: origin, radius: radius);
    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          gold.withValues(alpha: .34),
          gold.withValues(alpha: .12),
          gold.withValues(alpha: 0),
        ],
        stops: const [.2, .65, 1],
      ).createShader(bounds);
    const step = 2 * math.pi / _rays;
    for (var ray = 0; ray < _rays; ray++) {
      final path = Path()
        ..moveTo(origin.dx, origin.dy)
        ..arcTo(bounds, -math.pi / 2 + (ray - .22) * step, step * .44, false)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(PodiumRaysPainter oldDelegate) =>
      oldDelegate.gold != gold || !listEquals(oldDelegate.columns, columns);
}

class PodiumConfettiPainter extends CustomPainter {
  PodiumConfettiPainter(this.entrance, this.colors) : super(repaint: entrance);

  final Animation<double> entrance;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    final progress = const Interval(.62, 1).transform(entrance.value);
    if (progress <= 0 || progress >= 1) return;
    final paint = Paint();
    final random = math.Random(81);
    for (var i = 0; i < 44; i++) {
      final spread = (random.nextDouble() - .5) * size.width;
      final drop = size.height * (.3 + random.nextDouble() * .6);
      final x = size.width / 2 + spread * (.32 + .68 * progress);
      final y = size.height * .25 - 105 * progress + drop * progress * progress;
      final alpha =
          (progress * 8).clamp(0.0, 1.0) *
          ((1 - progress) * 2.5).clamp(0.0, 1.0);
      paint.color = colors[i % colors.length].withValues(alpha: alpha);
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(i + progress * (i.isEven ? 5 : -5));
      canvas.drawRect(const Rect.fromLTWH(-2.5, -4.5, 5, 9), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(PodiumConfettiPainter oldDelegate) =>
      oldDelegate.entrance != entrance || oldDelegate.colors != colors;
}
