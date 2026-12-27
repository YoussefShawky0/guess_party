import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/name_color.dart';

import 'dance_clock.dart';
import 'pyramid_painter.dart';

const _navy = Color(0xFF112D4E);
const _chip = Color(0xFF0A1929);

/// The first place of a pyramid dance, as drawn in the approved picture: the
/// pyramid takes the place of the first block, the winner's face hops and
/// tilts on its top under a crown, and two of the crew dance on its sides.
///
/// The picture is 390 wide, so the first place is 114 wide with an 8 gap on
/// each side. On a narrower phone the dancers shrink with the square of the
/// width, so they never reach the faces of the other two places.
class PyramidStage extends StatelessWidget {
  const PyramidStage({
    super.key,
    required this.face,
    required this.name,
    required this.nameColor,
    required this.score,
    required this.entrance,
    required this.dance,
    required this.rise,
    required this.crownDrop,
    required this.gap,
    required this.depth,
    required this.tied,
  });

  /// The winner's face with its frame, [faceSize] square.
  final Widget face;
  final String name;

  /// The chip is dark in both themes; only a gold name is coloured.
  final NameColor nameColor;
  final int score;
  final Animation<double> entrance;

  /// 0 to 1 over the whole dance; see [dancePhase].
  final Animation<double> dance;
  final Curve rise;
  final Curve crownDrop;

  /// The space between two places; the pyramid may fill it.
  final double gap;
  final double depth;

  /// Another place is first too. Its block is as tall as the pyramid's top,
  /// so the dancers shrink and stand about at the level of its top.
  final bool tied;

  static const faceSize = 88.0;

  /// Room above the face for the crown and the hop.
  static const _faceTop = 22.0;
  static const _apexY = _faceTop + faceSize + 3;
  static const _crew = 73.0;

  /// Where the middle of the face is, from the top of the stage.
  static const faceCenter = _faceTop + faceSize / 2;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final scale =
            math.min(1.0, math.pow(width / 114, 2).toDouble()) *
            (tied ? .8 : 1);
        return SizedBox(
          height: _apexY + PyramidPainter.height + depth,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: _apexY,
                left: 0,
                right: 0,
                child: _pyramid(context, width),
              ),
              Positioned.fill(
                child: IgnorePointer(
                  child: RepaintBoundary(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([entrance, dance]),
                      builder: (context, _) => _movers(width, scale),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _pyramid(BuildContext context, double width) {
    final textTheme = Theme.of(context).textTheme;
    // The drawing's base is 123 from the middle where the place is 65.
    final halfBase = (width / 2 + gap) * 123 / 65;
    final height = PyramidPainter.height + depth;
    return ClipRect(
      clipper: _PlaceClip(gap),
      child: AnimatedBuilder(
        animation: entrance,
        child: SizedBox(
          width: width,
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: PyramidPainter.height,
                child: CustomPaint(painter: PyramidPainter(halfBase: halfBase)),
              ),
              // The name stays on a dark chip in both themes.
              Positioned(
                top: 20,
                left: -gap,
                right: -gap,
                child: Center(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _chip,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 2,
                      ),
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: textTheme.titleLarge?.copyWith(
                          color: nameColor.on(_chip) ?? Colors.white,
                          fontSize: 18,
                          height: 1.2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: depth + 14,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '1',
                        style: textTheme.headlineMedium?.copyWith(
                          color: _navy,
                          fontSize: 42,
                          height: 1,
                        ),
                      ),
                      Text(
                        context.l10n.scorePoints(score),
                        style: textTheme.titleLarge?.copyWith(
                          color: _navy,
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        builder: (context, child) => Transform.translate(
          offset: Offset(0, height * (1 - rise.transform(entrance.value))),
          child: child,
        ),
      ),
    );
  }

  Widget _movers(double width, double scale) {
    final phase = dancePhase(dance.value);
    final arrival = const Interval(.49, .57).transform(entrance.value);
    final sway = danceSin(phase) * 12;
    final bounce = danceSin(phase, 1, .25).abs() * 9 * scale;
    final hop = danceSin(phase).abs() * 13;
    final tilt = danceSin(phase) * 9;
    final drop = crownDrop.transform(entrance.value);
    return Stack(
      clipBehavior: Clip.none,
      children: [
        for (final (asset, side, turn) in [
          ('tall_grin', -1, sway),
          ('round_grin', 1, -sway),
        ])
          Positioned(
            left:
                width / 2 +
                side * (tied ? 70 : 64) * scale -
                _crew * scale * .39,
            top: _apexY + (tied ? 44 : 66 * scale) - _crew * scale + scale,
            width: _crew * scale * .79,
            height: _crew * scale,
            child: Opacity(
              opacity: arrival,
              child: Transform.translate(
                offset: Offset(0, -bounce),
                child: Transform.rotate(
                  angle: turn * math.pi / 180,
                  alignment: const Alignment(0, .97),
                  child: Image.asset(
                    'assets/images/crew/$asset.png',
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              ),
            ),
          ),
        Positioned(
          top: _faceTop,
          left: 0,
          right: 0,
          height: faceSize + 3,
          child: Transform.translate(
            offset: Offset(0, -hop),
            child: Transform.rotate(
              angle: tilt * math.pi / 180,
              alignment: Alignment.bottomCenter,
              child: Align(
                alignment: Alignment.topCenter,
                child: SizedBox(
                  width: faceSize,
                  height: faceSize,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Positioned.fill(child: face),
                      Positioned(
                        top: -CrownPainter.faceTop,
                        left: 0,
                        right: 0,
                        child: Opacity(
                          opacity: arrival,
                          child: Transform.translate(
                            offset: Offset(0, -18 * (1 - drop)),
                            child: Center(
                              child: CustomPaint(
                                size: CrownPainter.size,
                                painter: const CrownPainter(),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// The place and the gap on both sides: the pyramid may fill the gap, but it
/// never reaches the blocks of the other places or the neighbouring faces.
class _PlaceClip extends CustomClipper<Rect> {
  const _PlaceClip(this.gap);

  final double gap;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(-gap, 0, size.width + gap, size.height);

  @override
  bool shouldReclip(_PlaceClip oldClipper) => oldClipper.gap != gap;
}
