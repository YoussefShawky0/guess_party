import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/seat_layout.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/talk_budget.dart';

SeatLayout _layout(
  int count, {
  double width = 360,
  double cardHeight = 30,
  TextDirection direction = TextDirection.ltr,
}) => seatLayout(
  count: count,
  width: width,
  cardHeight: cardHeight,
  direction: direction,
);

Rect _card(SeatLayout layout, Seat seat) => Rect.fromCenter(
  center: seat.card,
  width: layout.cardSize.width,
  height: layout.cardSize.height,
);

void main() {
  for (final direction in TextDirection.values) {
    for (final width in [320.0, 360.0, 560.0]) {
      for (var count = 4; count <= 10; count++) {
        group('$count seats, $width wide, ${direction.name}', () {
          final layout = _layout(count, width: width, direction: direction);

          test('everything is inside the scene', () {
            expect(layout.seats, hasLength(count));
            for (final seat in layout.seats) {
              final face = Rect.fromCircle(
                center: seat.face,
                radius: seat.faceRadius,
              );
              final card = _card(layout, seat);
              for (final rect in [face, card]) {
                expect(rect.left, greaterThanOrEqualTo(0));
                expect(rect.right, lessThanOrEqualTo(width));
                expect(rect.top, greaterThanOrEqualTo(0));
                expect(rect.bottom, lessThanOrEqualTo(layout.height));
              }
              // Shoulders are 44 units either side of the anchor.
              expect(seat.anchor.dx - 44 * seat.scale, greaterThanOrEqualTo(0));
              expect(
                seat.anchor.dx + 44 * seat.scale,
                lessThanOrEqualTo(width),
              );
            }
          });

          test('no two faces touch and no two cards overlap', () {
            for (var a = 0; a < count; a++) {
              for (var b = a + 1; b < count; b++) {
                final one = layout.seats[a];
                final two = layout.seats[b];
                expect(
                  (one.face - two.face).distance,
                  greaterThanOrEqualTo(one.faceRadius + two.faceRadius),
                  reason: 'faces $a and $b',
                );
                expect(
                  _card(layout, one).overlaps(_card(layout, two)),
                  isFalse,
                  reason: 'cards $a and $b',
                );
              }
            }
          });

          test('every seat is painted once', () {
            expect(layout.paintOrder.toList()..sort(), [
              for (var i = 0; i < count; i++) i,
            ]);
          });

          test('the lamp and its light clear the players', () {
            final top = layout.seats.map((s) => s.face.dy - s.faceRadius);
            // The lamp is 102 units tall from the top of its cord.
            expect(top.reduce(math.min), greaterThan(102 * layout.lampScale));
            expect(layout.tableY, lessThan(layout.height));
          });
        });
      }
    }
  }

  test('right to left mirrors every position and tilt', () {
    for (var count = 4; count <= 10; count++) {
      final ltr = _layout(count);
      final rtl = _layout(count, direction: TextDirection.rtl);
      for (var i = 0; i < count; i++) {
        expect(
          rtl.seats[i].anchor.dx,
          closeTo(360 - ltr.seats[i].anchor.dx, 1e-9),
        );
        expect(rtl.seats[i].anchor.dy, ltr.seats[i].anchor.dy);
        expect(rtl.seats[i].card.dx, closeTo(360 - ltr.seats[i].card.dx, 1e-9));
        expect(rtl.seats[i].card.dy, ltr.seats[i].card.dy);
        expect(rtl.seats[i].cardAngle, closeTo(-ltr.seats[i].cardAngle, 1e-12));
      }
    }
  });

  test('the first player is on the reading side', () {
    for (var count = 4; count <= 10; count++) {
      final ltr = _layout(count).seats;
      final rtl = _layout(count, direction: TextDirection.rtl).seats;
      expect(ltr[0].card.dx, lessThan(ltr[1].card.dx));
      expect(rtl[0].card.dx, greaterThan(rtl[1].card.dx));
    }
  });

  test('five: the middle one is raised and its card is lowest', () {
    final seats = _layout(5).seats;
    expect(seats[2].anchor.dy, lessThan(seats[1].anchor.dy));
    expect(seats[2].anchor.dy, lessThan(seats[0].anchor.dy));
    expect(seats[1].anchor.dx, 360 - seats[3].anchor.dx);
    for (final i in [0, 1, 3, 4]) {
      expect(seats[2].card.dy, greaterThan(seats[i].card.dy));
    }
  });

  test('four: a level, balanced row', () {
    final seats = _layout(4).seats;
    expect({for (final seat in seats) seat.anchor.dy}, hasLength(1));
    final xs = [for (final seat in seats) seat.anchor.dx];
    expect(xs.first + xs.last, closeTo(360, 1e-9));
    expect(xs[1] + xs[2], closeTo(360, 1e-9));
  });

  test('six to ten: the first half in front, cards in two rows', () {
    for (var count = 6; count <= 10; count++) {
      final seats = _layout(count).seats;
      final front = (count + 1) ~/ 2;
      for (var i = 1; i < front; i++) {
        expect(seats[i].anchor.dy, seats[0].anchor.dy);
      }
      for (var i = front; i < count; i++) {
        expect(seats[i].anchor.dy, lessThan(seats[0].anchor.dy));
        expect(seats[i].card.dy, greaterThan(seats[0].card.dy));
      }
    }
  });

  test('taller cards push the rows apart instead of overlapping', () {
    for (final count in [5, 10]) {
      final tall = _layout(count, cardHeight: 64);
      for (var a = 0; a < count; a++) {
        for (var b = a + 1; b < count; b++) {
          expect(
            _card(tall, tall.seats[a]).overlaps(_card(tall, tall.seats[b])),
            isFalse,
            reason: '$count: $a and $b',
          );
        }
      }
      expect(tall.height, greaterThan(_layout(count).height));
      expect(tall.cardSize.height, 64);
    }
  });

  test('a narrower scene is the same picture, smaller', () {
    final wide = _layout(10);
    final narrow = _layout(10, width: 320);
    for (var i = 0; i < 10; i++) {
      expect(
        narrow.seats[i].anchor.dx,
        closeTo(wide.seats[i].anchor.dx * 320 / 360, 1e-9),
      );
    }
    expect(narrow.unit, closeTo(320 / 360, 1e-12));
  });

  group('talkBudget', () {
    TalkBudget budget(double viewport) => talkBudget(
      viewport: viewport,
      fixed: 500,
      crew: 100,
      tail: 16,
      minGap: 12,
    );

    test('the gap takes what is left while the crew fits', () {
      final roomy = budget(800);
      expect((roomy.showCrew, roomy.gap), (true, 200));
      final tight = budget(612);
      expect((tight.showCrew, tight.gap), (true, 12));
    });

    test('then the crew goes and the gap takes over again', () {
      final short = budget(611);
      expect((short.showCrew, short.gap), (false, 95));
    });

    test('then the gap stays small and the scene scrolls', () {
      final tiny = budget(480);
      expect((tiny.showCrew, tiny.gap), (false, 12));
    });
  });
}
