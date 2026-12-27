import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'dance_clock.dart';

const _gold = Color(0xFFF5B83D);
const _teal = Color(0xFF14B8A6);
const _tau = 2 * math.pi;

/// Twelve gold and teal rays that turn one ray-step per loop, from the
/// winner's face. The origin is the face centre, measured in this canvas.
class DanceRaysPainter extends CustomPainter {
  DanceRaysPainter(this.dance, this.originY) : super(repaint: dance);

  final Animation<double> dance;
  final double originY;

  static const _rays = 12;
  static const _fadeIn = 28.0;
  static const _fadeOut = 70.0;

  @override
  void paint(Canvas canvas, Size size) {
    // Sideways the rays reach the edges of the screen. Up under the headline
    // and down under the podium they fade out instead of ending in a line.
    final bounds = Rect.fromLTRB(-1000, 0, size.width + 1000, size.height);
    canvas.saveLayer(bounds, Paint());
    final phase = dancePhase(dance.value);
    final origin = Offset(size.width / 2, originY);
    final radius = size.width * .85;
    final paint = Paint();
    for (var ray = 0; ray < _rays; ray++) {
      final from = (ray + phase) * _tau / _rays;
      final to = from + _tau / 26;
      paint.color = (ray.isOdd ? _gold : _teal).withValues(alpha: .3);
      canvas.drawPath(
        Path()
          ..moveTo(origin.dx, origin.dy)
          ..lineTo(
            origin.dx + radius * math.cos(from),
            origin.dy + radius * math.sin(from),
          )
          ..lineTo(
            origin.dx + radius * math.cos(to),
            origin.dy + radius * math.sin(to),
          )
          ..close(),
        paint,
      );
    }
    canvas
      ..drawRect(
        bounds,
        Paint()
          ..blendMode = BlendMode.dstIn
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: const [
              Color(0x00000000),
              Color(0xFF000000),
              Color(0xFF000000),
              Color(0x00000000),
            ],
            stops: [0, _fadeIn / size.height, 1 - _fadeOut / size.height, 1],
          ).createShader(bounds),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(DanceRaysPainter oldDelegate) =>
      oldDelegate.dance != dance || oldDelegate.originY != originY;
}

/// Eighteen pieces that fall once per loop while the dance runs, and none at
/// rest.
class DanceConfettiPainter extends CustomPainter {
  DanceConfettiPainter(this.dance) : super(repaint: dance);

  final Animation<double> dance;

  static const _pieces = 18;
  static const _colors = [
    Color(0xFFEF4444),
    _gold,
    Color(0xFF22C55E),
    Color(0xFF38BDF8),
    Color(0xFFEC4899),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (dance.value <= 0 || dance.value >= 1) return;
    final phase = dancePhase(dance.value);
    final paint = Paint();
    for (var k = 0; k < _pieces; k++) {
      final x = ((k * 67 + 20) % 380 + 5) / 390 * size.width;
      final y = (((k * 53) % 440 + phase * 440) % 440) / 440 * size.height;
      paint.color = _colors[k % _colors.length];
      canvas
        ..save()
        ..translate(x, y)
        ..rotate((k * 40 + phase * 360) * math.pi / 180)
        ..drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 9, 6),
            const Radius.circular(1.5),
          ),
          paint,
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(DanceConfettiPainter oldDelegate) =>
      oldDelegate.dance != dance;
}
