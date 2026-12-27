import 'package:flutter/material.dart';

const _ink = Color(0xFF0B1622);
const _gold = Color(0xFFF5B83D);
const _goldShade = Color(0xFFB7811A);
const _jewel = Color(0xFF38BDF8);

/// A shape with the dark outline of the crew drawings.
void _inked(Canvas canvas, Path path, Color color, double stroke) {
  canvas
    ..drawPath(path, Paint()..color = color)
    ..drawPath(
      path,
      Paint()
        ..color = _ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeJoin = StrokeJoin.round,
    );
}

/// The pyramid of the approved drawing, apex at the top middle. [halfBase] is
/// how far the base reaches from the middle; the stage clips what goes past
/// its own place.
class PyramidPainter extends CustomPainter {
  const PyramidPainter({required this.halfBase});

  final double halfBase;

  /// The drawing is 186 high; its shaded side starts 67 of 123 from the middle.
  static const height = 186.0;
  static const _shadeFrom = 67 / 123;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.width / 2;
    final apex = Offset(middle, 0);
    final right = Offset(middle + halfBase, height);
    final left = Offset(middle - halfBase, height);
    final shadeFoot = Offset(middle + halfBase * _shadeFrom, height);
    _inked(canvas, Path()..addPolygon([apex, right, left], true), _gold, 5);
    _inked(
      canvas,
      Path()..addPolygon([apex, right, shadeFoot], true),
      _goldShade,
      4,
    );
  }

  @override
  bool shouldRepaint(PyramidPainter oldDelegate) =>
      oldDelegate.halfBase != halfBase;
}

/// The small crown on the winner's head. The origin of its canvas is where
/// the crown meets the top of the face.
class CrownPainter extends CustomPainter {
  const CrownPainter();

  static const size = Size(48, 30);

  /// Distance from the top of the canvas to the top of the face.
  static const faceTop = 21.0;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(size.width / 2, faceTop)
      ..scale(.62);
    final crown = Path()
      ..moveTo(-34, 8)
      ..quadraticBezierTo(0, -12, 34, 8)
      ..lineTo(36, -8)
      ..quadraticBezierTo(22, -12, 18, -26)
      ..quadraticBezierTo(8, -16, 0, -30)
      ..quadraticBezierTo(-8, -16, -18, -26)
      ..quadraticBezierTo(-22, -12, -36, -8)
      ..close();
    _inked(canvas, crown, _gold, 6);
    final jewel = Path()
      ..addOval(Rect.fromCircle(center: const Offset(0, -6), radius: 6));
    _inked(canvas, jewel, _jewel, 4);
  }

  @override
  bool shouldRepaint(CrownPainter oldDelegate) => false;
}
