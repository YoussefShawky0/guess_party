import 'dart:math' as math;
import 'dart:ui';

/// Width of the approved drawing. Every number below is in its units; the
/// result is scaled to the real width.
const double kSceneUnits = 360;

/// Where the face sits above a seat's anchor, and its radius, in body units.
const double kFaceLift = 28;
const double kFaceRadius = 34;

/// A name card's height in drawing units at card scale 1. The width is the
/// slot a player has, see [seatLayout].
const double kCardHeight = 30;

/// Cards shrink when two rows of players share the table.
double seatCardScale(int count) => count > 5 ? 0.9 : 1;

/// One player's place at the table. Everything is in logical pixels, measured
/// from the top of the lamp cord and the left edge of the scene.
class Seat {
  const Seat({
    required this.anchor,
    required this.scale,
    required this.card,
    required this.cardAngle,
  });

  /// Top centre of the shoulders.
  final Offset anchor;

  /// Pixels per drawing unit of this body.
  final double scale;

  /// Centre of the name card.
  final Offset card;

  /// Radians, clockwise.
  final double cardAngle;

  Offset get face => anchor.translate(0, -kFaceLift * scale);
  double get faceRadius => kFaceRadius * scale;
}

class SeatLayout {
  const SeatLayout({
    required this.seats,
    required this.paintOrder,
    required this.unit,
    required this.height,
    required this.tableY,
    required this.lampScale,
    required this.coneTop,
    required this.coneBottom,
    required this.cardSize,
    required this.cardScale,
  });

  /// In reading order: seat 0 is the first player and, in a right-to-left
  /// layout, the one furthest to the right.
  final List<Seat> seats;

  /// Seat indices, back to front.
  final List<int> paintOrder;

  /// Pixels per drawing unit.
  final double unit;

  /// Down to the bottom of the lowest card.
  final double height;

  /// Where the table's top edge meets the sides of the scene.
  final double tableY;

  /// Pixels per drawing unit of the lamp.
  final double lampScale;
  final double coneTop;
  final double coneBottom;
  final Size cardSize;
  final double cardScale;
}

class _Spot {
  const _Spot(this.x, this.y, this.scale, this.cardX, this.cardY, this.degrees);

  final double x;
  final double y;
  final double scale;
  final double cardX;
  final double cardY;
  final double degrees;
}

/// Seats for [count] players in a scene [width] wide. [cardHeight] is the
/// real height of a name card in pixels: large text makes taller cards, and
/// the rows must keep their gap.
///
/// Up to 5 players share one row (the middle one raised when there are 5), 6
/// or more sit in two rows. The first row holds the first half of the players.
SeatLayout seatLayout({
  required int count,
  required double width,
  required double cardHeight,
  required TextDirection direction,
}) {
  assert(count >= 0 && width > 0 && cardHeight > 0);
  final unit = width / kSceneUnits;
  final cardScale = seatCardScale(count);
  final cardUnits = cardHeight / unit;
  final many = count > 5;
  final spots = many
      ? _twoRows(count, cardUnits)
      : count == 5
      ? _five(cardUnits)
      : _level(count);
  // As wide as the slot between neighbours on a row, less a small gap: names
  // need every bit of it.
  final cardWidth = many
      ? 68.0
      : count == 5
      ? 68.0
      : 74.0;
  final rtl = direction == TextDirection.rtl;
  double x(double value) => (rtl ? kSceneUnits - value : value) * unit;
  final turn = rtl ? -1 : 1;

  var bottom = 0.0;
  for (final spot in spots) {
    // The extra few units cover the tilt of the card's corners.
    bottom = math.max(bottom, spot.cardY + cardUnits / 2 + 4);
  }
  final shift = many ? 46.0 : 44.0;
  return SeatLayout(
    seats: [
      for (final spot in spots)
        Seat(
          anchor: Offset(x(spot.x), spot.y * unit),
          scale: spot.scale * unit,
          card: Offset(x(spot.cardX), spot.cardY * unit),
          cardAngle: turn * spot.degrees * math.pi / 180,
        ),
    ],
    paintOrder: _paintOrder(count),
    unit: unit,
    height: (bottom + 8) * unit,
    tableY: (many ? 306 : 320) * unit,
    lampScale: (many ? 1.0 : 1.12) * unit,
    coneTop: (150 - shift) * unit,
    coneBottom: (600 - shift) * unit,
    cardSize: Size(
      cardWidth * unit,
      math.max(cardHeight, kCardHeight * cardScale * unit),
    ),
    cardScale: cardScale,
  );
}

List<int> _paintOrder(int count) {
  if (count == 5) return const [2, 0, 4, 1, 3];
  if (count <= 5) return [for (var i = 0; i < count; i++) i];
  final front = (count + 1) ~/ 2;
  return [
    for (var i = front; i < count; i++) i,
    for (var i = 0; i < front; i++) i,
  ];
}

/// One level row, evenly spaced.
List<_Spot> _level(int count) {
  final mid = (count - 1) / 2;
  return [
    for (var i = 0; i < count; i++)
      () {
        final edge = mid == 0 ? 0.0 : (i - mid) / mid;
        return _Spot(
          180 + (i - mid) * 78,
          250,
          1,
          180 + (i - mid) * 78,
          338 + 8 * edge.abs(),
          6 * edge,
        );
      }(),
  ];
}

/// The drawing's five: the middle one raised, the outer ones a little bigger.
/// The outer seats sit slightly wider than in the drawing so no two faces
/// touch.
List<_Spot> _five(double cardUnits) {
  // The middle card drops below its neighbours and keeps a gap to them.
  final middle = math.max(374.0, 336 + cardUnits + 8);
  return [
    const _Spot(48, 252, 1.04, 48, 348, -7),
    const _Spot(120, 248, 0.98, 120, 336, -3),
    _Spot(180, 218, 0.9, 180, middle, 0),
    const _Spot(240, 248, 0.98, 240, 336, 3),
    const _Spot(312, 252, 1.04, 312, 348, 7),
  ];
}

/// Two rows: the first half in front with cards on the upper row, the rest
/// behind with cards on the lower row.
List<_Spot> _twoRows(int count, double cardUnits) {
  final front = (count + 1) ~/ 2;
  final back = count - front;
  final frontStep = math.min(71.0, 284 / (front - 1));
  final backStep = math.min(66.0, 360 / (back + 1));
  final frontMid = (front - 1) / 2;
  final backMid = (back - 1) / 2;
  final frontCardY = [
    for (var i = 0; i < front; i++) 326 + 6 * (i - frontMid).abs(),
  ];
  // The lower row keeps a gap under the highest-dropped front card.
  final backCardY = math.max(
    372.0,
    frontCardY.reduce(math.max) + cardUnits + 10,
  );
  return [
    for (var i = 0; i < front; i++)
      _Spot(
        180 + (i - frontMid) * frontStep,
        258,
        0.7,
        180 + (i - frontMid) * frontStep,
        frontCardY[i],
        (i - frontMid) * 3,
      ),
    for (var i = 0; i < back; i++)
      _Spot(
        180 + (i - backMid) * backStep,
        190,
        0.62,
        // The lower cards fan out wider than the faces above them.
        180 + (i - backMid) * backStep * 1.2,
        backCardY,
        0,
      ),
  ];
}
