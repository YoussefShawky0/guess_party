import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'crew_scene_art.dart';

/// The lamp act: it trembles, goes out for a moment and comes back.
const lampLength = Duration(milliseconds: 1800);

/// Darkest the picture gets, with [lampShade] at 1.
const lampShadeOpacity = .62;

/// The bulb when it is out: a dim grey amber.
const _bulbOff = Color(0xFF6B5F45);

typedef _Points = List<(double, double)>;

// (milliseconds, value) pairs.
const _lightPoints = <(double, double)>[
  (0, 1),
  (150, .70),
  (300, 1),
  (475, .45),
  (650, .85),
  (850, 0),
  (1200, 0),
  (1320, .25),
  (1450, 0),
  (1800, 1),
];

const _shadePoints = <(double, double)>[
  (0, 0),
  (650, 0),
  (850, 1),
  (1450, 1),
  (1800, 0),
];

double _along(_Points points, double t) {
  final ms = t.clamp(0.0, 1.0) * lampLength.inMilliseconds;
  for (var i = 1; i < points.length; i++) {
    final (end, to) = points[i];
    if (ms <= end) {
      final (start, from) = points[i - 1];
      final u = (ms - start) / (end - start);
      return from + (to - from) * Curves.easeInOut.transform(u);
    }
  }
  return points.last.$2;
}

/// Light of the bulb and cone at [t] (0..1 along the act): 1 is full light.
double lampLight(double t) => _along(_lightPoints, t);

/// How dark the whole picture is at [t]. It dims once and does not follow the
/// small tremble of [lampLight], so nothing flashes (WCAG 2.3.1).
double lampShade(double t) => _along(_shadePoints, t);

/// Swing of the lamp in degrees at [t]: small, damped, 0 at both ends.
double lampSwing(double t) {
  final u = t.clamp(0.0, 1.0);
  return 2 * (1 - u) * (1 - u) * math.sin(7 * math.pi * u);
}

/// Cord, shade, bulb and light cone. The whole lamp swings about the point
/// where it hangs, at the top edge.
class CrewSceneLampPainter extends CustomPainter {
  CrewSceneLampPainter({
    required this.lamp,
    required this.scale,
    required this.dx,
    required this.top,
  }) : super(repaint: lamp);

  final Animation<double> lamp;
  final double scale;
  final double dx;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final t = lamp.value;
    final light = lampLight(t);
    final hang = Offset(180, -top / scale);

    canvas.save();
    canvas.translate(dx, top);
    canvas.scale(scale);
    canvas.translate(hang.dx, hang.dy);
    canvas.rotate(lampSwing(t) * math.pi / 180);
    canvas.translate(-hang.dx, -hang.dy);

    if (light > 0) {
      canvas.drawPath(
        Path()
          ..moveTo(180, 0)
          ..lineTo(-30, 330)
          ..lineTo(390, 330)
          ..close(),
        Paint()..color = CrewSceneColors.cone.withValues(alpha: .45 * light),
      );
    }

    final line = Paint()
      ..color = CrewSceneColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(hang, const Offset(180, 0), line);
    final shade = Path()
      ..moveTo(150, 0)
      ..lineTo(210, 0)
      ..lineTo(226, 30)
      ..lineTo(134, 30)
      ..close();
    canvas.drawPath(shade, Paint()..color = CrewSceneColors.lamp);
    canvas.drawPath(shade, line);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(180, 32), width: 56, height: 16),
      Paint()..color = Color.lerp(_bulbOff, CrewSceneColors.bulb, light)!,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(CrewSceneLampPainter old) =>
      old.lamp != lamp || old.scale != scale || old.dx != dx || old.top != top;
}

/// The navy layer that darkens the picture once while the lamp is out.
class CrewSceneShadePainter extends CustomPainter {
  CrewSceneShadePainter({required this.lamp}) : super(repaint: lamp);

  final Animation<double> lamp;

  @override
  void paint(Canvas canvas, Size size) {
    final shade = lampShade(lamp.value);
    if (shade <= 0) return;
    canvas.drawRect(
      Offset.zero & size,
      Paint()
        ..color = CrewSceneColors.ink.withValues(
          alpha: lampShadeOpacity * shade,
        ),
    );
  }

  @override
  bool shouldRepaint(CrewSceneShadePainter old) => old.lamp != lamp;
}
