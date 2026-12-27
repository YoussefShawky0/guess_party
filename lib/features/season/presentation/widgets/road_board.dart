import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

const _ink = Color(0xFF0A1929);
const _roadBlue = Color(0xFF3F72AF);
const _stepBlue = Color(0xFF1C4D8D);
const _gold = Color(0xFFF5B83D);
const _tickGreen = Color(0xFF15803D);

/// The 30 steps of a road in a snake of six rows of five, drawn on a 390 x 446
/// board that is scaled to the width of the phone. Step 1 is at the bottom
/// right and the bag of coins at the top, whatever the language: it is a board,
/// not text.
///
/// Spoken as one summary, never as 30 nodes.
class RoadBoard extends StatelessWidget {
  const RoadBoard({
    super.key,
    required this.steps,
    required this.userId,
    required this.name,
    required this.avatarId,
  });

  final int steps;
  final String userId;
  final String name;
  final String? avatarId;

  static const double width = 390;
  static const double height = 446;
  static const prizeSteps = [7, 10, 14, 20, 21, 30];

  /// The centre of [step] (1 to 30) on the board.
  static Offset pointOf(int step) {
    final row = (step - 1) ~/ 5;
    final column = (step - 1) % 5;
    return Offset(
      row.isOdd ? 57.0 + column * 69 : 333.0 - column * 69,
      404.0 - row * 70,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final finished = steps >= Season.roadLength;
    final current = steps.clamp(1, Season.roadLength);
    final summary = finished
        ? l10n.seasonRoadDone
        : l10n.seasonRoadSummary(current);
    final colors = AppColors.of(context);
    return Semantics(
      label: summary,
      container: true,
      child: ExcludeSemantics(
        // The numbers are part of the drawing, not text to enlarge.
        child: MediaQuery.withNoTextScaling(
          child: AspectRatio(
            aspectRatio: width / height,
            child: FittedBox(
              child: SizedBox(
                width: width,
                height: height,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: CustomPaint(
                        painter: _TrackPainter(
                          reached: current,
                          rest: colors.surface,
                        ),
                      ),
                    ),
                    for (var step = 1; step <= Season.roadLength; step++)
                      if (step != current || finished)
                        _node(colors, step, done: finished || step < current),
                    if (!finished) _face(current),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _node(AppColorsTheme colors, int step, {required bool done}) {
    final at = pointOf(step);
    if (prizeSteps.contains(step)) {
      return _Prize(step: step, at: at, done: done);
    }
    return done
        ? _DoneDisc(at: at)
        : _NumberDisc(step: step, at: at, colors: colors);
  }

  Widget _face(int current) {
    final at = pointOf(current);
    return Positioned(
      left: at.dx - 29,
      top: at.dy - 35,
      child: SizedBox(
        key: const Key('road-face'),
        width: 58,
        height: 70,
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              top: 0,
              child: Container(
                width: 58,
                height: 58,
                decoration: const BoxDecoration(
                  color: _gold,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: PlayerAvatar(
                  name: name,
                  size: 50,
                  avatarId: AvatarCatalog.resolve(avatarId, seed: userId),
                ),
              ),
            ),
            Positioned(
              top: 51,
              child: CustomPaint(
                size: const Size(20, 13),
                painter: _PointerPainter(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  const _TrackPainter({required this.reached, required this.rest});

  final int reached;
  final Color rest;

  Path _pathTo(int last) {
    final path = Path();
    for (var step = 1; step <= last; step++) {
      final point = RoadBoard.pointOf(step);
      if (step == 1) {
        path.moveTo(point.dx, point.dy);
      } else if ((step - 1) % 5 == 0) {
        // A half turn at the end of each row, bulging outwards.
        path.arcToPoint(
          point,
          radius: const Radius.circular(35),
          clockwise: point.dx < 195,
        );
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    Paint stroke(Color color) => Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(_pathTo(Season.roadLength), stroke(rest))
      ..drawPath(_pathTo(reached), stroke(_roadBlue));
  }

  @override
  bool shouldRepaint(_TrackPainter old) =>
      old.reached != reached || old.rest != rest;
}

class _PointerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      Path()
        ..moveTo(0, 0)
        ..lineTo(size.width, 0)
        ..lineTo(size.width / 2, size.height)
        ..close(),
      Paint()..color = _gold,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => false;
}

class _TickPainter extends CustomPainter {
  const _TickPainter(this.scale, this.strokeWidth);

  final double scale;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - 6 * scale, c.dy)
        ..relativeLineTo(4.5 * scale, 4.5 * scale)
        ..relativeLineTo(8 * scale, -9 * scale),
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_TickPainter old) =>
      old.scale != scale || old.strokeWidth != strokeWidth;
}

Widget _centred(Offset at, double size, Widget child) => Positioned(
  left: at.dx - size / 2,
  top: at.dy - size / 2,
  width: size,
  height: size,
  child: child,
);

class _DoneDisc extends StatelessWidget {
  const _DoneDisc({required this.at});

  final Offset at;

  @override
  Widget build(BuildContext context) => _centred(
    at,
    33,
    DecoratedBox(
      decoration: const BoxDecoration(shape: BoxShape.circle, color: _ink),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: _stepBlue,
          ),
          child: CustomPaint(
            painter: const _TickPainter(1, 3.4),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );
}

class _NumberDisc extends StatelessWidget {
  const _NumberDisc({
    required this.step,
    required this.at,
    required this.colors,
  });

  final int step;
  final Offset at;
  final AppColorsTheme colors;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return _centred(
      at,
      36.5,
      DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: dark ? _ink : colors.background,
          border: Border.all(color: _roadBlue, width: 2.5),
        ),
        child: Center(
          // The figure of the drawing sits a little under the middle.
          child: Padding(
            padding: const EdgeInsets.only(top: 3),
            child: Text(
              '$step',
              style: seasonText(
                context,
                size: 15,
                weight: 800,
                color: dark ? const Color(0xFFDBE2EF) : colors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A prize on the road: the picture, its label and, once reached, a green tick.
class _Prize extends StatelessWidget {
  const _Prize({required this.step, required this.at, required this.done});

  final int step;
  final Offset at;
  final bool done;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: Stack(
        clipBehavior: Clip.none,
        children: [..._picture(context), if (done) _tick()],
      ),
    );
  }

  Widget _tick() => _centred(
    at + const Offset(23, -18),
    23,
    DecoratedBox(
      decoration: const BoxDecoration(shape: BoxShape.circle, color: _ink),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: _tickGreen,
          ),
          child: CustomPaint(
            painter: const _TickPainter(.75, 2.8),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    ),
  );

  List<Widget> _picture(BuildContext context) {
    switch (step) {
      case 30:
        return [
          Positioned(
            left: at.dx - 33,
            top: at.dy - 29.5,
            width: 66,
            height: 66,
            child: Image.asset(SeasonArt.bag, fit: BoxFit.contain),
          ),
          _label(context, '+150', Offset(at.dx, at.dy + 32), 16),
        ];
      case 20:
        return [
          _centred(
            at,
            44,
            const DecoratedBox(
              decoration: BoxDecoration(shape: BoxShape.circle, color: _ink),
            ),
          ),
          _centred(
            at + const Offset(0, 3),
            64,
            Image.asset(FrameId.royal.asset!),
          ),
          _centred(
            at + const Offset(0, 5),
            40,
            Center(
              child: Text(
                '20',
                style: seasonText(
                  context,
                  size: 15,
                  weight: 800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ];
      case 10:
        return [
          _centred(
            at + const Offset(0, -1),
            72,
            Transform.rotate(
              angle: -7 * math.pi / 180,
              child: Center(
                child: Container(
                  width: 58,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: const Color(0xFFBE185D),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _ink, width: 2),
                  ),
                  child: Text(
                    context.l10n.seasonNameSticker,
                    style: seasonText(
                      context,
                      size: 16,
                      weight: 800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ];
      default:
        return [
          for (final (size, offset) in const [
            (36.0, Offset(-31, -23)),
            (36.0, Offset(-5, -23)),
            (42.0, Offset(-21, -17)),
          ])
            Positioned(
              left: at.dx + offset.dx,
              top: at.dy + offset.dy,
              width: size,
              height: size,
              child: Image.asset(SeasonArt.coin, fit: BoxFit.contain),
            ),
          _label(context, '+12', Offset(at.dx, at.dy + 27.5), 15),
        ];
    }
  }

  /// Gold figure with a dark outline: readable on the road in both themes.
  Widget _label(BuildContext context, String text, Offset centre, double size) {
    final style = seasonText(context, size: size, weight: 800, color: _gold);
    return Positioned(
      left: centre.dx - 40,
      top: centre.dy - 14,
      width: 80,
      height: 28,
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: Text(
            text,
            style: style.copyWith(
              // Eight hard shadows make the outline of a sticker.
              shadows: [
                for (var i = 0; i < 8; i++)
                  Shadow(
                    color: _ink,
                    offset: Offset.fromDirection(i * math.pi / 4, 2.5),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
