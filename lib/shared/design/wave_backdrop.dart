import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/ambient_loop.dart';

/// Three colours in the family of one avatar colour, dark enough for white
/// text on top.
///
/// Limits, both checked by tests:
/// - the lightest pixel the painter can make has white contrast of at least
///   4.5:1. The painter only blends these three colours with normal alpha, so
///   no pixel is lighter than [lightest], the largest value of each channel;
/// - that pixel is also darker than the avatar's own colour (see [_cap]), so
///   the face stays the brightest thing next to it.
class WavePalette {
  const WavePalette._(this.deep, this.mid, this.glow);

  /// [glow] keeps the avatar's own hue, so the waves match the face. The
  /// darker two lean towards the app's navy, never towards red or olive.
  factory WavePalette.from(Color color) {
    final hsl = HSLColor.fromColor(color);
    // Muted colours need colour added or they turn grey when darkened.
    final saturation = math.max(hsl.saturation, _minSaturation);
    final cap = _cap(color);

    // Shortest way round the colour wheel to navy, -180..180.
    final toNavy = (_navyHue - hsl.hue + 540) % 360 - 180;
    // Orange is opposite navy and would pass through red: it keeps its hue.
    final lean = toNavy.abs() > 120 ? 0.0 : toNavy.clamp(-_hueShift, _hueShift);

    Color at(double share, double lightness) => HSLColor.fromAHSL(
      1,
      (hsl.hue + lean * share) % 360,
      saturation,
      lightness,
    ).toColor();

    WavePalette scaled(double k) => WavePalette._(
      at(1, _deepLightness * k),
      at(0.5, _midLightness * k),
      at(0, _glowLightness * k),
    );

    var palette = scaled(1);
    if (palette.lightest.computeLuminance() <= cap) return palette;
    // Lightness only goes down, and every channel falls with it.
    var low = 0.0;
    var high = 1.0;
    palette = scaled(low);
    for (var i = 0; i < 24; i++) {
      final k = (low + high) / 2;
      final candidate = scaled(k);
      if (candidate.lightest.computeLuminance() <= cap) {
        low = k;
        palette = candidate;
      } else {
        high = k;
      }
    }
    return palette;
  }

  static const double _navyHue = 235;
  static const double _hueShift = 35;
  static const double _minSaturation = 0.65;
  static const double _deepLightness = 0.13;
  static const double _midLightness = 0.27;
  static const double _glowLightness = 0.42;

  /// White on a colour of luminance 0.17 is 4.8:1, which leaves room for
  /// the 8-bit rounding of blended pixels.
  static const double _contrastCap = 0.17;
  static const double _avatarShare = 0.75;
  static const double _darkestCap = 0.02;

  static double _cap(Color avatar) => (avatar.computeLuminance() * _avatarShare)
      .clamp(_darkestCap, _contrastCap);

  final Color deep;
  final Color mid;
  final Color glow;

  /// The lightest colour any blend of the three can reach.
  Color get lightest => Color.from(
    alpha: 1,
    red: math.max(deep.r, math.max(mid.r, glow.r)),
    green: math.max(deep.g, math.max(mid.g, glow.g)),
    blue: math.max(deep.b, math.max(mid.b, glow.b)),
  );
}

/// A slowly moving, wavy gradient behind [child]: the avatar colour of the
/// imposter on the round result.
///
/// It is an [AmbientLoop], so it follows the same reduce-motion and battery
/// rules as the game background. One [AnimationController] drives the painter
/// through `repaint:`, nothing rebuilds per frame. It fills the box the child
/// gives it.
class WaveBackdrop extends StatelessWidget {
  const WaveBackdrop({super.key, required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final palette = WavePalette.from(color);
    return AmbientLoop(
      duration: WavePainter.loop,
      builder: (context, animation) => Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: WavePainter(animation, palette)),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _Ribbon {
  const _Ribbon({
    required this.base,
    required this.amplitude,
    required this.length,
    required this.speed,
    required this.phase,
    required this.top,
    required this.bottom,
  });

  /// Height of the middle line and the swing, as parts of the box height.
  final double base;
  final double amplitude;

  /// Wavelength as a part of the box width.
  final double length;

  /// Whole cycles per loop, negative moves the other way.
  final int speed;
  final double phase;
  final Color Function(WavePalette) top;
  final Color Function(WavePalette) bottom;
}

final _ribbons = <_Ribbon>[
  _Ribbon(
    base: 0.34,
    amplitude: 0.09,
    length: 1.0,
    speed: 1,
    phase: 0,
    top: (p) => p.glow.withValues(alpha: 0.8),
    bottom: (p) => p.mid.withValues(alpha: 0.1),
  ),
  _Ribbon(
    base: 0.58,
    amplitude: 0.1,
    length: 0.75,
    speed: -2,
    phase: 2.1,
    top: (p) => p.glow.withValues(alpha: 0.75),
    bottom: (p) => p.deep.withValues(alpha: 0.2),
  ),
  _Ribbon(
    base: 0.8,
    amplitude: 0.07,
    length: 0.55,
    speed: 3,
    phase: 4.2,
    top: (p) => p.mid.withValues(alpha: 0.9),
    bottom: (p) => p.deep.withValues(alpha: 0.45),
  ),
];

/// Paints the drifting gradient and three sine ribbons.
///
/// Every moving term is a whole number of cycles per [loop], so the end of the
/// loop joins its start with no jump. No blur and no blend modes: a pixel is
/// always a normal-alpha mix of the three [WavePalette] colours.
class WavePainter extends CustomPainter {
  WavePainter(this.animation, this.palette) : super(repaint: animation);

  static const loop = Duration(seconds: 12);
  static const _steps = 36;
  static const _tau = math.pi * 2;

  final Animation<double> animation;
  final WavePalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final t = animation.value;
    final rect = Offset.zero & size;

    final angle = 0.9 + 0.35 * math.sin(_tau * t);
    final dir = Offset(math.cos(angle), math.sin(angle));
    final half = (size.width * dir.dx.abs() + size.height * dir.dy.abs()) / 2;
    final centre = rect.center;
    final midStop = 0.5 + 0.18 * math.sin(_tau * t + 1);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = ui.Gradient.linear(
          centre - dir * half,
          centre + dir * half,
          [palette.deep, palette.mid, palette.glow],
          [0, midStop, 1],
        ),
    );

    for (final ribbon in _ribbons) {
      final swing = size.height * ribbon.amplitude;
      final baseline = size.height * ribbon.base;
      final length = size.width * ribbon.length;
      // The swing breathes once per loop.
      final height = swing * (1 + 0.25 * math.sin(_tau * t + ribbon.phase));
      final shift = _tau * ribbon.speed * t + ribbon.phase;
      final path = Path()..moveTo(0, size.height);
      for (var i = 0; i <= _steps; i++) {
        final x = size.width * i / _steps;
        final y = baseline + height * math.sin(_tau * x / length + shift);
        path.lineTo(x, y);
      }
      path
        ..lineTo(size.width, size.height)
        ..close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(0, baseline - swing * 1.25),
            Offset(0, size.height),
            [ribbon.top(palette), ribbon.bottom(palette)],
          ),
      );
    }
  }

  @override
  bool shouldRepaint(WavePainter oldDelegate) =>
      oldDelegate.palette != palette || oldDelegate.animation != animation;
}
