import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';

/// Seconds left from which the clock turns red, like the ring did.
const int kUrgentSeconds = 10;

/// The lamp hanging from its cord with the time inside its light. Meant for
/// [RoundCountdown.builder]: that widget already announces the time.
///
/// [scale] is pixels per drawing unit. The painted lamp is 124 by 102 units;
/// its cord starts at the top edge.
class TalkLamp extends StatelessWidget {
  const TalkLamp({super.key, required this.seconds, required this.scale});

  final int seconds;
  final double scale;

  static Size sizeOf(double scale) => Size(124 * scale, 102 * scale);

  @override
  Widget build(BuildContext context) {
    final k = scale;
    return SizedBox.fromSize(
      size: sizeOf(k),
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _LampPainter(k))),
          Positioned(
            left: 4 * k + 8 * k,
            top: 48 * k,
            width: 116 * k - 16 * k,
            height: 54 * k,
            child: Center(
              child: FittedBox(
                child: Text(
                  formatRoundTime(seconds),
                  textDirection: TextDirection.ltr,
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                    fontSize: 41 * k,
                    height: 1.1,
                    color: seconds <= kUrgentSeconds
                        ? AppColors.sceneUrgent
                        : AppColors.textDark,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _LampPainter extends CustomPainter {
  const _LampPainter(this.k);

  final double k;

  Paint _ink(double width) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeJoin = StrokeJoin.round
    ..strokeCap = StrokeCap.round
    ..color = AppColors.sceneInk;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..translate(62 * k, 14 * k)
      ..scale(k);
    final shade = Path()
      ..moveTo(-38, 0)
      ..lineTo(38, 0)
      ..lineTo(62, 40)
      ..lineTo(-62, 40)
      ..close();
    final glass = RRect.fromRectAndRadius(
      const Rect.fromLTWH(-58, 34, 116, 54),
      const Radius.circular(27),
    );
    canvas
      ..drawLine(const Offset(0, -14), const Offset(0, 4), _ink(9))
      ..drawPath(shade, Paint()..color = AppColors.rewardGold)
      ..drawPath(shade, _ink(5))
      ..drawRRect(glass, Paint()..color = AppColors.sceneLampLight)
      ..drawRRect(glass, _ink(5));
  }

  @override
  bool shouldRepaint(_LampPainter old) => old.k != k;
}
