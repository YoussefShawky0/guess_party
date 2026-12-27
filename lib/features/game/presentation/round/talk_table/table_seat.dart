import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import 'seat_layout.dart';
import 'table_painters.dart';

/// A player behind the table: the face in a circle on drawn shoulders in the
/// colour behind that avatar. The face is the same picture as everywhere else.
class TableSeat extends StatelessWidget {
  const TableSeat({
    super.key,
    required this.player,
    required this.seat,
    this.frameId = FrameId.plain,
  });

  final Player player;
  final Seat seat;

  /// Replaces the dark ring. The table scene clips at its edge, so a frame's
  /// outer decoration of the outermost seats can be cut a little.
  final FrameId frameId;

  /// Where the widget's top-left corner goes, given the seat's anchor.
  static Offset cornerOf(Seat seat) => Offset(
    seat.anchor.dx - kSeatHalfWidth * seat.scale,
    seat.anchor.dy - kSeatAbove * seat.scale,
  );

  static Size sizeOf(Seat seat) => Size(
    2 * kSeatHalfWidth * seat.scale,
    (kSeatAbove + kSeatBelow) * seat.scale,
  );

  @override
  Widget build(BuildContext context) {
    final avatarId = AvatarCatalog.resolve(
      player.avatarId,
      seed: player.userId,
    );
    final radius = seat.faceRadius;
    final ring = 4.5 * seat.scale;
    final framed = frameId != FrameId.plain;
    return ExcludeSemantics(
      child: SizedBox.fromSize(
        size: sizeOf(seat),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: ShouldersPainter(
                  color: PlayerAvatar.backgroundFor(
                    name: player.username,
                    avatarId: avatarId,
                  ),
                  scale: seat.scale,
                ),
              ),
            ),
            Positioned(
              left: kSeatHalfWidth * seat.scale - radius,
              top: (kSeatAbove - kFaceLift) * seat.scale - radius,
              child: Container(
                width: radius * 2,
                height: radius * 2,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: framed ? Colors.transparent : AppColors.sceneInk,
                    width: ring,
                  ),
                ),
                child: PlayerAvatar(
                  name: player.username,
                  size: radius * 2 - ring * 2,
                  avatarId: avatarId,
                  frameId: frameId,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
