import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'crew_scene_art.dart';
import 'crew_scene_frame.dart';
import 'crew_scene_lamp.dart';

/// The whole lamp swings about the point where its cord starts: the top edge
/// of the scene, or just under the Dynamic Island.
void _swing(Canvas canvas, CrewFrame frame, double act) {
  final hang = Offset(frame.lampX, frame.hangTop);
  canvas.translate(hang.dx, hang.dy);
  canvas.rotate(lampSwing(act) * math.pi / 180);
  canvas.translate(-hang.dx, -hang.dy);
}

/// The light cone, under the crew.
class CrewConePainter extends CustomPainter {
  CrewConePainter({required this.lamp, required this.frame})
    : super(repaint: lamp.changes);

  final CrewLamp lamp;
  final CrewFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    final light = lamp.light;
    if (light <= 0) return;
    canvas.save();
    _swing(canvas, frame, lamp.act.value);
    final tip = Offset(frame.lampX, frame.lampTop);
    final reach = (frame.coneBottom - tip.dy) * .69;
    canvas.drawPath(
      Path()
        ..moveTo(tip.dx, tip.dy)
        ..lineTo(tip.dx - reach, frame.coneBottom)
        ..lineTo(tip.dx + reach, frame.coneBottom)
        ..close(),
      Paint()..color = CrewSceneColors.cone.withValues(alpha: .45 * light),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(CrewConePainter old) =>
      old.lamp != lamp || old.frame != frame;
}

/// Cord, shade and bulb, above the night layer so the lamp stays in sight.
class CrewLampPainter extends CustomPainter {
  CrewLampPainter({required this.lamp, required this.frame})
    : super(repaint: lamp.changes);

  final CrewLamp lamp;
  final CrewFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    final light = lamp.light;
    canvas.save();
    _swing(canvas, frame, lamp.act.value);
    canvas.translate(frame.lampX, frame.lampTop);
    canvas.scale(frame.lampScale);

    final line = Paint()
      ..color = CrewSceneColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(
      Offset(0, (frame.hangTop - frame.lampTop) / frame.lampScale),
      Offset.zero,
      line,
    );
    final shade = Path()
      ..moveTo(-30, 0)
      ..lineTo(30, 0)
      ..lineTo(46, 30)
      ..lineTo(-46, 30)
      ..close();
    canvas.drawPath(
      shade,
      Paint()
        ..color = Color.lerp(
          CrewSceneColors.lampOff,
          CrewSceneColors.lamp,
          light,
        )!,
    );
    canvas.drawPath(shade, line);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(0, 32), width: 56, height: 16),
      Paint()
        ..color = Color.lerp(
          CrewSceneColors.bulbOff,
          CrewSceneColors.bulb,
          light,
        )!,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(CrewLampPainter old) =>
      old.lamp != lamp || old.frame != frame;
}

/// The navy layer that darkens the picture: once for the act, and for as long
/// as the player keeps the lamp out.
class CrewShadePainter extends CustomPainter {
  CrewShadePainter({required this.lamp}) : super(repaint: lamp.changes);

  final CrewLamp lamp;

  @override
  void paint(Canvas canvas, Size size) {
    final shade = lamp.shade;
    if (shade <= 0) return;
    final color = lamp.hasStartupShade
        ? CrewSceneColors.nightSky
        : CrewSceneColors.night;
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = color.withValues(alpha: shade),
    );
  }

  @override
  bool shouldRepaint(CrewShadePainter old) => old.lamp != lamp;
}

/// The table in front of the bodies. Its top edge runs flat past the drawing
/// so it fills a wide screen, and it is filled down to the bottom of the
/// canvas, with no line there.
class CrewTablePainter extends CustomPainter {
  const CrewTablePainter(this.frame);

  final CrewFrame frame;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(frame.dx, frame.top);
    canvas.scale(frame.scale);
    final reach = frame.dx / frame.scale + 40;
    final bottom = (size.height - frame.top) / frame.scale + 2;

    final edge = Path()
      ..moveTo(-reach, 268)
      ..lineTo(-20, 268)
      ..quadraticBezierTo(180, 224, 380, 268)
      ..lineTo(360 + reach, 268);
    canvas.drawPath(
      Path.from(edge)
        ..lineTo(360 + reach, bottom)
        ..lineTo(-reach, bottom)
        ..close(),
      Paint()..color = CrewSceneColors.table,
    );
    canvas.drawPath(
      edge,
      Paint()
        ..color = CrewSceneColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.drawPath(
      Path()
        ..moveTo(-reach, 280)
        ..lineTo(0, 280)
        ..quadraticBezierTo(180, 240, 360, 280)
        ..lineTo(360 + reach, 280),
      Paint()
        ..color = CrewSceneColors.cone.withValues(alpha: .6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(CrewTablePainter old) => old.frame != frame;
}
