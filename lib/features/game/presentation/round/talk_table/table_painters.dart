import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

import 'seat_layout.dart';

Paint _ink(double width) => Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = width
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round
  ..color = AppColors.sceneInk;

/// The light cone under the lamp. [left] is where the 360-unit drawing starts
/// when the screen is wider than the drawing.
class ConePainter extends CustomPainter {
  const ConePainter({required this.layout, required this.left});

  final SeatLayout layout;
  final double left;

  @override
  void paint(Canvas canvas, Size size) {
    final u = layout.unit;
    final path = Path()
      ..moveTo(left + 130 * u, layout.coneTop)
      ..lineTo(left + 230 * u, layout.coneTop)
      ..lineTo(left + 460 * u, layout.coneBottom)
      ..lineTo(left - 100 * u, layout.coneBottom)
      ..close();
    canvas.drawPath(
      path,
      Paint()..color = AppColors.primaryLight.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(ConePainter old) =>
      old.layout != layout || old.left != left;
}

/// The curved table, filled down to the bottom of the scene.
class TablePainter extends CustomPainter {
  const TablePainter({required this.layout, required this.left});

  final SeatLayout layout;
  final double left;

  @override
  void paint(Canvas canvas, Size size) {
    final u = layout.unit;
    final y = layout.tableY;
    final from = left - 20 * u;
    final to = left + 380 * u;
    final top = Path()
      ..moveTo(from, y)
      ..quadraticBezierTo(left + 180 * u, y - 44 * u, to, y);
    final bottom = size.height;
    final body = Path.from(top)
      ..lineTo(to, bottom)
      ..lineTo(from, bottom)
      ..close();
    canvas.drawPath(body, Paint()..color = AppColors.secondaryDark);
    // A screen wider than the drawing: the table runs on flat to both sides.
    for (final (start, end) in [(0.0, from), (to, size.width)]) {
      if (end > start) {
        canvas
          ..drawRect(
            Rect.fromLTRB(start, y, end, bottom),
            Paint()..color = AppColors.secondaryDark,
          )
          ..drawLine(Offset(start, y), Offset(end, y), _ink(6 * u));
      }
    }
    canvas.drawPath(top, _ink(6 * u));
    final shine = Path()
      ..moveTo(left, y + 12 * u)
      ..quadraticBezierTo(
        left + 180 * u,
        y - 28 * u,
        left + 360 * u,
        y + 12 * u,
      );
    canvas.drawPath(
      shine,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5 * u
        ..strokeCap = StrokeCap.round
        ..color = AppColors.primaryLight.withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(TablePainter old) =>
      old.layout != layout || old.left != left;
}

/// Room around a seat's shoulders, in body units.
const double kSeatHalfWidth = 50;
const double kSeatAbove = 68;
const double kSeatBelow = 64;

/// Drawn shoulders, origin at the seat anchor.
class ShouldersPainter extends CustomPainter {
  const ShouldersPainter({required this.color, required this.scale});

  final Color color;
  final double scale;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(kSeatHalfWidth * scale, kSeatAbove * scale)
      ..scale(scale);
    final body = Path()
      ..moveTo(-44, 60)
      ..cubicTo(-46, 14, -26, -2, 0, -2)
      ..cubicTo(26, -2, 46, 14, 44, 60)
      ..close();
    final shade = Path()
      ..moveTo(20, 4)
      ..cubicTo(40, 12, 42, 36, 40, 58)
      ..lineTo(26, 58)
      ..close();
    canvas
      ..drawPath(body, Paint()..color = color)
      ..drawPath(shade, Paint()..color = AppColors.sceneShade)
      ..drawPath(body, _ink(5));
  }

  @override
  bool shouldRepaint(ShouldersPainter old) =>
      old.color != color || old.scale != scale;
}
