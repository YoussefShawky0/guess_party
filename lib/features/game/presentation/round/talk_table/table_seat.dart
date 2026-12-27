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

  /// Replaces the dark ring and stays inside it.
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
    // A frame takes the place of the dark ring, and the face shrinks so that
    // the frame ends where the ring did: it cannot reach past the seat.
    final framed = PlayerAvatar.framedIn(radius * 2, frameId);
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
                  border: framed
                      ? null
                      : Border.all(color: AppColors.sceneInk, width: ring),
                ),
                child: framed
                    ? PlayerAvatar(
                        name: player.username,
                        size: radius * 2,
                        avatarId: avatarId,
                        frameId: frameId,
                        fitFrame: true,
                      )
                    : PlayerAvatar(
                        name: player.username,
                        size: radius * 2 - ring * 2,
                        avatarId: avatarId,
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
