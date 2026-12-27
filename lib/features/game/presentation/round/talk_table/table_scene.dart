import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:guess_party/features/auth/domain/entities/player.dart';

import 'name_card.dart';
import 'seat_layout.dart';
import 'table_painters.dart';
import 'table_seat.dart';
import 'talk_lamp.dart';

/// The room: light cone, lamp, players behind the curved table and their name
/// cards on it. The scene is [SeatLayout.height] tall; [lamp] is the one that
/// shows the time, built by the caller so the clock stays in one place.
class TableScene extends StatelessWidget {
  const TableScene({
    super.key,
    required this.players,
    required this.layout,
    required this.lamp,
  });

  final List<Player> players;
  final SeatLayout layout;
  final Widget lamp;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        // The drawing is centred when the screen is wider than it.
        final left = (box.maxWidth - kSceneUnits * layout.unit) / 2;
        final lampSize = TalkLamp.sizeOf(layout.lampScale);
        final cardUnit = layout.unit * layout.cardScale;
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            // The light ends under the table edge: further down it would show
            // as a hairline along the bottom of the scene.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: layout.tableY + 6 * layout.unit,
              child: ClipRect(
                child: CustomPaint(
                  painter: ConePainter(layout: layout, left: left),
                ),
              ),
            ),
            Positioned(
              left: box.maxWidth / 2 - lampSize.width / 2,
              top: 0,
              child: lamp,
            ),
            for (final index in layout.paintOrder)
              Positioned.fromRect(
                rect:
                    (TableSeat.cornerOf(
                      layout.seats[index],
                    ).translate(left, 0)) &
                    TableSeat.sizeOf(layout.seats[index]),
                child: TableSeat(
                  player: players[index],
                  seat: layout.seats[index],
                  frameId: players[index].frameId,
                ),
              ),
            Positioned.fill(
              child: CustomPaint(
                painter: TablePainter(layout: layout, left: left),
              ),
            ),
            Positioned.fill(
              child: Semantics(
                container: true,
                explicitChildNodes: true,
                child: Stack(
                  children: [
                    for (final (index, player) in players.indexed)
                      Positioned(
                        left:
                            left +
                            layout.seats[index].card.dx -
                            layout.cardSize.width / 2,
                        top:
                            layout.seats[index].card.dy -
                            layout.cardSize.height / 2,
                        child: Semantics(
                          // The cards are drawn in a different order than
                          // they are read: the middle one sits lower.
                          sortKey: OrdinalSortKey(index.toDouble()),
                          label: player.username,
                          excludeSemantics: true,
                          child: Transform.rotate(
                            angle: layout.seats[index].cardAngle,
                            child: NameCard(
                              name: player.username,
                              size: layout.cardSize,
                              unit: cardUnit,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
