import 'dart:math' as math;

import 'package:flutter/material.dart';

const profileCaseBoardInk = Color(0xFF0B1622);
const _board = Color(0xFF2A629C);
const _warm = Color(0xFFFFF3C4);
const _red = Color(0xFFEF4444);
const _lightRadius = 185.0;
// The approved browser render rounds the 2.5 px CSS border to 2 px.
const _photoBorder = 2.0;

class ProfileCaseBoardGeometry {
  ProfileCaseBoardGeometry({
    required double width,
    required this.statusTop,
    required this.topShift,
    required double lowerShift,
    required double avatarTop,
  }) : sceneWidth = math.min(width, 390),
       sceneLeft = math.max(0, (width - 390) / 2),
       scale = math.min(width / 390, 1),
       lightY = statusTop + avatarTop + 62 {
    final upper = statusTop + topShift + 38;
    final lower = statusTop + topShift + 176 + lowerShift;
    _photos = [
      _Photo(this, 'tall_look', 22, upper, -8, 0xFF8CC4F2, 3, -6),
      _Photo(this, 'pear_look', 294, upper, 7, 0xFFF5B83D, 0, -16),
      _Photo(this, 'round_grin', 24, lower, 6, 0xFF5B3FA8, 0, -34),
      _Photo(this, 'imposter_hide', 292, lower, -6, 0xFF7F1D1D, 0, -14),
    ];
  }

  final double sceneWidth;
  final double sceneLeft;
  final double scale;
  final double statusTop;
  final double topShift;
  final double lightY;
  late final List<_Photo> _photos;

  double x(double value) => sceneLeft + value * scale;
  Offset get light => Offset(x(195), lightY);
  Iterable<Rect> get photoBounds => _photos.map((photo) => photo.bounds);
  double get lowerPhotoBottom =>
      math.max(_photos[2].bounds.bottom, _photos[3].bounds.bottom);
  double get upperPhotoBottom =>
      math.max(_photos[0].bounds.bottom, _photos[1].bounds.bottom);
}

class _Photo {
  const _Photo(
    this.scene,
    this.asset,
    this.x,
    this.y,
    this.degrees,
    this.background,
    this.cx,
    this.cy,
  );

  final ProfileCaseBoardGeometry scene;
  final String asset;
  final double x, y, degrees, cx, cy;
  final int background;

  double get angle => degrees * math.pi / 180;
  Rect get rect =>
      Rect.fromLTWH(scene.x(x), y, 74 * scene.scale, 85.84 * scene.scale);
  Offset get pin => Offset(rect.center.dx, y + 8 * scene.scale);

  Rect get bounds {
    final center = rect.center;
    final halfWidth =
        (rect.width * math.cos(angle) + rect.height * math.sin(angle).abs()) /
        2;
    final halfHeight =
        (rect.height * math.cos(angle) + rect.width * math.sin(angle).abs()) /
        2;
    final paper = Rect.fromCenter(
      center: center,
      width: 2 * halfWidth,
      height: 2 * halfHeight,
    );
    return paper.expandToInclude(
      paper.shift(
        Offset(-math.sin(angle), math.cos(angle)) * (5 * scene.scale),
      ),
    );
  }

  Widget image(double pixelRatio) {
    final scale = scene.scale;
    final width = 74 * 1.12 * scale;
    return Positioned.fromRect(
      rect: rect,
      child: Transform.rotate(
        angle: angle,
        child: Stack(
          children: [
            Positioned(
              left: (4 + _photoBorder) * scale,
              right: (4 + _photoBorder) * scale,
              top: (4 + _photoBorder) * scale,
              height: 74 * .78 * scale,
              child: ColoredBox(
                color: Color(background),
                child: Stack(
                  children: [
                    Positioned(
                      left: (-8 + cx) * scale,
                      top: cy * scale,
                      width: width,
                      child: Image.asset(
                        'assets/images/crew/$asset.png',
                        cacheWidth: (width * pixelRatio * 2).ceil(),
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileCaseBoard extends StatelessWidget {
  const ProfileCaseBoard({super.key, required this.geometry});

  final ProfileCaseBoardGeometry geometry;

  @override
  Widget build(BuildContext context) {
    final pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return ExcludeSemantics(
      child: IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _BoardPainter(geometry),
            foregroundPainter: _ThreadPainter(geometry),
            child: Stack(
              fit: StackFit.expand,
              children: [
                for (final photo in geometry._photos) photo.image(pixelRatio),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BoardPainter extends CustomPainter {
  const _BoardPainter(this.scene);

  final ProfileCaseBoardGeometry scene;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = _board;
    canvas.drawRect(Offset.zero & size, paint);
    paint.color = const Color(0x99143860);
    for (var y = scene.statusTop; y > 0; y -= 300) {
      _dots(canvas, size, paint, y - 300, bottom: scene.statusTop);
    }
    for (var y = scene.statusTop; y < size.height; y += 300) {
      _dots(canvas, size, paint, y);
    }
    canvas.drawCircle(
      scene.light,
      _lightRadius,
      Paint()
        ..shader =
            RadialGradient(
              colors: [_warm.withValues(alpha: .5), _warm.withValues(alpha: 0)],
            ).createShader(
              Rect.fromCircle(center: scene.light, radius: _lightRadius),
            ),
    );

    final frame = RRect.fromRectAndRadius(
      Rect.fromLTRB(0, -40, size.width, size.height - 6),
      const Radius.circular(31),
    );
    paint.style = PaintingStyle.stroke;
    canvas.drawRRect(
      frame,
      paint
        ..color = profileCaseBoardInk
        ..strokeWidth = 17,
    );
    canvas.drawRRect(
      frame,
      paint
        ..color = const Color(0xFFC98A25)
        ..strokeWidth = 11,
    );

    for (final photo in scene._photos) {
      canvas.save();
      canvas.translate(photo.rect.center.dx, photo.rect.center.dy);
      canvas.rotate(photo.angle);
      final paper = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset.zero,
          width: photo.rect.width,
          height: photo.rect.height,
        ),
        Radius.circular(4 * scene.scale),
      );
      paint.style = PaintingStyle.fill;
      canvas.drawRRect(
        paper.shift(Offset(0, 5 * scene.scale)),
        paint..color = const Color(0x47050D18),
      );
      canvas.drawRRect(paper, paint..color = profileCaseBoardInk);
      canvas.drawRRect(
        paper.deflate(_photoBorder * scene.scale),
        paint..color = const Color(0xFFF9F7F7),
      );
      canvas.restore();
    }
  }

  void _dots(
    Canvas canvas,
    Size size,
    Paint paint,
    double y, {
    double? bottom,
  }) {
    for (var x = scene.sceneLeft % 390 - 390; x < size.width; x += 390) {
      for (var i = 0; i < 150; i++) {
        final center = Offset(x + (i * 73) % 382 + 4, y + (i * 47) % 292 + 4);
        if (bottom == null || center.dy < bottom) {
          canvas.drawCircle(center, 1.6 + (i % 3) * .7, paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(_BoardPainter oldDelegate) => oldDelegate.scene != scene;
}

class _ThreadPainter extends CustomPainter {
  const _ThreadPainter(this.scene);

  final ProfileCaseBoardGeometry scene;

  @override
  void paint(Canvas canvas, Size size) {
    final [upperLeft, upperRight, lowerLeft, lowerRight] = scene._photos;
    final scale = scene.scale;
    final upperControl = upperLeft.pin.dy + 42;
    final lowerControl = lowerLeft.pin.dy - 12;
    final upper = Path()
      ..moveTo(upperLeft.pin.dx, upperLeft.pin.dy)
      ..quadraticBezierTo(
        scene.x(125),
        upperControl,
        scene.x(195),
        scene.lightY - 8,
      )
      ..quadraticBezierTo(
        scene.x(265),
        upperControl,
        upperRight.pin.dx,
        upperRight.pin.dy,
      );
    final lower = Path()
      ..moveTo(lowerLeft.pin.dx, lowerLeft.pin.dy)
      ..quadraticBezierTo(
        scene.x(120),
        lowerControl,
        scene.x(195),
        scene.lightY,
      )
      ..quadraticBezierTo(
        scene.x(270),
        lowerControl,
        lowerRight.pin.dx,
        lowerRight.pin.dy,
      );
    final paint = Paint()..style = PaintingStyle.stroke;
    for (final path in [upper, lower]) {
      canvas.drawPath(
        path.shift(Offset(0, 3 * scale)),
        paint
          ..color = const Color(0x735E0F0F)
          ..strokeWidth = 5.5 * scale,
      );
      canvas.drawPath(
        path,
        paint
          ..color = _red
          ..strokeWidth = 3 * scale,
      );
    }

    paint.style = PaintingStyle.fill;
    for (final photo in scene._photos) {
      final point = photo.pin;
      canvas.drawOval(
        Rect.fromCenter(
          center: point + const Offset(2, 5) * scale,
          width: 12 * scale,
          height: 7 * scale,
        ),
        paint..color = const Color(0x590B1622),
      );
      canvas.drawCircle(
        point,
        8.25 * scale,
        paint..color = profileCaseBoardInk,
      );
      canvas.drawCircle(point, 5.75 * scale, paint..color = _red);
      canvas.drawCircle(
        point + const Offset(-2, -2.4) * scale,
        2 * scale,
        paint..color = const Color(0xCCFFFFFF),
      );
    }
  }

  @override
  bool shouldRepaint(_ThreadPainter oldDelegate) => oldDelegate.scene != scene;
}
