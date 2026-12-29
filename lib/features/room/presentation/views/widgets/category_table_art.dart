import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/crew_scene_frame.dart';

class CategoryTableArt extends StatelessWidget {
  const CategoryTableArt({
    super.key,
    required this.scale,
    required this.inset,
    required this.width,
    required this.table,
  });

  final double scale;
  final double inset;
  final double width;
  final bool table;

  @override
  Widget build(BuildContext context) {
    final left = (width - 360 * scale) / 2;
    return IgnorePointer(
      child: ExcludeSemantics(
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _TablePainter(scale, left, inset, table)),
            if (!table) ...[
              _character('tall', left + 4 * scale, 144, 150),
              _character('round', left + 360 * scale - 2 * scale, 152, 146),
            ],
          ],
        ),
      ),
    );
  }

  Widget _character(String name, double edge, double top, double height) {
    final spriteWidth = height * 450 / 570 * scale;
    final right = name == 'round';
    return Positioned(
      left: right ? edge - spriteWidth : edge,
      top: inset + top * scale,
      width: spriteWidth,
      height: height * scale,
      child: Image.asset(
        'assets/images/crew/${name}_look.png',
        fit: BoxFit.contain,
      ),
    );
  }
}

class _TablePainter extends CustomPainter {
  const _TablePainter(this.scale, this.left, this.inset, this.table);

  final double scale;
  final double left;
  final double inset;
  final bool table;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(left, inset);
    canvas.scale(scale);
    if (table) {
      _paintTable(canvas, (size.width - left) / scale);
    } else {
      _paintLamp(canvas);
    }
    canvas.restore();
  }

  void _paintLamp(Canvas canvas) {
    canvas.drawPath(
      Path()
        ..moveTo(180, 34)
        ..lineTo(-20, 368)
        ..lineTo(380, 368)
        ..close(),
      Paint()..color = CrewSceneColors.cone.withValues(alpha: .45),
    );
    final ink = Paint()
      ..color = CrewSceneColors.ink
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round;
    final hang = (lampHangTop(inset) - inset) / scale;
    canvas.drawLine(Offset(180, hang), const Offset(180, 34), ink);
    final shade = Path()
      ..moveTo(156, 32)
      ..lineTo(204, 32)
      ..lineTo(216, 56)
      ..lineTo(144, 56)
      ..close();
    canvas.drawPath(shade, Paint()..color = CrewSceneColors.lamp);
    canvas.drawPath(shade, ink..style = PaintingStyle.stroke);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(180, 58), width: 48, height: 14),
      Paint()..color = CrewSceneColors.bulb,
    );
  }

  void _paintTable(Canvas canvas, double right) {
    final edge = math.max(20.0, left / scale + 6);
    final rim = Path()
      ..moveTo(-edge, 294)
      ..lineTo(-20, 294)
      ..quadraticBezierTo(180, 248, 380, 294)
      ..lineTo(math.max(380, right + 6), 294);
    final surface = Path.from(rim)
      ..lineTo(math.max(380, right + 6), 368)
      ..lineTo(-edge, 368)
      ..close();
    canvas.drawPath(surface, Paint()..color = CrewSceneColors.table);
    canvas.drawPath(
      rim,
      Paint()
        ..color = CrewSceneColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6,
    );
  }

  @override
  bool shouldRepaint(_TablePainter oldDelegate) =>
      scale != oldDelegate.scale ||
      left != oldDelegate.left ||
      inset != oldDelegate.inset ||
      table != oldDelegate.table;
}
