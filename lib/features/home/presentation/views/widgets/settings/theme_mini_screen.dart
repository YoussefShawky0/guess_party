import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// A small drawn phone screen: light, dark, or split on the diagonal for
/// "like phone". Drawn on an 84 x 54 grid and scaled to the width it gets.
class ThemeMiniScreen extends StatelessWidget {
  const ThemeMiniScreen(this.mode, {super.key});

  final ThemeMode mode;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: _MiniPainter.width / _MiniPainter.height,
      child: CustomPaint(painter: _MiniPainter(mode)),
    ),
  );
}

class _MiniPainter extends CustomPainter {
  const _MiniPainter(this.mode);

  static const double width = 84;
  static const double height = 54;

  final ThemeMode mode;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / width, size.height / height);
    final screen = RRect.fromLTRBR(
      0,
      0,
      width,
      height,
      const Radius.circular(10),
    );
    canvas.save();
    canvas.clipRRect(screen);
    if (mode == ThemeMode.dark) {
      _screen(canvas, dark: true);
    } else {
      _screen(canvas, dark: false);
      if (mode == ThemeMode.system) {
        canvas.clipPath(
          Path()
            ..moveTo(46, 0)
            ..lineTo(84, 0)
            ..lineTo(84, 54)
            ..lineTo(30, 54)
            ..close(),
        );
        _screen(canvas, dark: true);
      }
    }
    canvas.restore();
  }

  void _screen(Canvas canvas, {required bool dark}) {
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, width, height),
      Paint()
        ..color = dark
            ? AppColors.background
            : AppColors.settingsBackgroundLight,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(10, 10, 52, 18, const Radius.circular(4)),
      Paint()..color = dark ? AppColors.textPrimary : AppColors.primaryDark,
    );
    canvas.drawRRect(
      RRect.fromLTRBR(10, 26, 74, 44, const Radius.circular(7)),
      Paint()..color = AppColors.primary,
    );
  }

  @override
  bool shouldRepaint(_MiniPainter old) => old.mode != mode;
}
