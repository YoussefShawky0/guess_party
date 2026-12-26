import 'package:flutter/widgets.dart';

import 'crew_scene_art.dart';

/// One eye of a character: where it is in the character's own drawing (from its
/// feet) and how wide.
class CrewEye {
  const CrewEye(this.x, this.y, this.radius, {this.outline = 2.5});
  final double x;
  final double y;
  final double radius;

  /// How far the clip reaches past the white: the ink line round the eye is 4
  /// wide, so 2.5 takes all of it.
  final double outline;
}

/// The eyes of each character, taken from `tool/art/crew.js`. They are the
/// same in every pose; only the pupils move.
const crewEyes = <CrewMember, List<CrewEye>>{
  CrewMember.tall: [CrewEye(-15, -108, 14), CrewEye(16, -108, 14)],
  // The box's clip stops short of the gold ring of its glasses.
  CrewMember.box: [
    CrewEye(-21, -62, 18, outline: -.5),
    CrewEye(23, -62, 18, outline: -.5),
  ],
  CrewMember.round: [CrewEye(-14, -74, 13), CrewEye(15, -74, 13)],
  CrewMember.pear: [CrewEye(-13, -96, 13), CrewEye(15, -96, 13)],
};

const imposterEyes = [CrewEye(-24, -86, 15), CrewEye(25, -86, 15)];

/// Cuts a character picture down to its eyes, so the same picture, in the same
/// pose and place, can be shown bright over the night layer.
class CrewEyeClipper extends CustomClipper<Path> {
  const CrewEyeClipper(this.eyes);

  final List<CrewEye> eyes;

  @override
  Path getClip(Size size) {
    final path = Path();
    for (final eye in eyes) {
      path.addOval(
        Rect.fromCircle(
          center: Offset(crewFeetX + eye.x, crewFeetY + eye.y),
          radius: eye.radius + eye.outline,
        ),
      );
    }
    return path;
  }

  @override
  bool shouldReclip(CrewEyeClipper old) => old.eyes != eyes;
}
