import 'package:flutter/widgets.dart';

/// Fixed palette of the scene: the drawing looks the same in light and dark.
class CrewSceneColors {
  const CrewSceneColors._();

  static const ink = Color(0xFF0B1622);
  static const sky = Color(0xFF133A6B);
  static const cone = Color(0xFF4988C4);
  static const table = Color(0xFF0F2854);
  static const lamp = Color(0xFFF5B83D);
  static const bulb = Color(0xFFFFF3C4);

  /// The lamp fixture when the light is out.
  static const lampOff = Color(0xFF6B5A2F);
  static const bulbOff = Color(0xFF2C2A22);

  /// The navy that covers the picture while the lamp is out.
  static const night = Color(0xFF050D18);

  /// The opaque startup shade, also used by the launch screens.
  static const nightSky = Color(0xFF081629);

  /// Controls that sit on the picture: a dark glass, white text, a light
  /// second line. A test keeps both texts above 4.5:1 on the glass.
  static const glass = Color(0xD90A1929);
  static const onGlass = Color(0xFFFFFFFF);
  static const onGlassMuted = Color(0xFFBDE8F5);
  static const chip = Color(0x45000000);

  /// The empty part of a progress bar on the glass.
  static const track = Color(0xFF0A1929);
}

/// Size of the drawing; everything below is in these units.
const crewSceneWidth = 360.0;
const crewSceneHeight = 372.0;

/// Size of one character picture; the feet are at ([crewFeetX], [crewFeetY]).
const crewPictureWidth = 150.0;
const crewPictureHeight = 190.0;
const crewFeetX = 75.0;
const crewFeetY = 185.0;

/// Size and centre of a card picture.
const crewCardSize = 120.0;

enum CrewMember { tall, box, round, pear }

/// Where one character stands: feet position, size and tilt (degrees).
class CrewSpot {
  const CrewSpot(this.x, this.y, this.scale, this.tilt);
  final double x;
  final double y;
  final double scale;
  final double tilt;
}

class CrewCardSpot {
  const CrewCardSpot(this.x, this.y, this.tilt);
  final double x;
  final double y;
  final double tilt;
}

const crewSpots = <CrewMember, CrewSpot>{
  CrewMember.tall: CrewSpot(44, 276, .86, -6),
  CrewMember.pear: CrewSpot(262, 254, .84, 3),
  CrewMember.box: CrewSpot(112, 276, .86, -2),
  CrewMember.round: CrewSpot(326, 280, .84, 5),
};

/// Drawing order: the later one is in front.
const crewOrder = [
  CrewMember.tall,
  CrewMember.pear,
  CrewMember.box,
  CrewMember.round,
];

const crewCards = <CrewMember, CrewCardSpot>{
  CrewMember.tall: CrewCardSpot(34, 282, -10),
  CrewMember.box: CrewCardSpot(104, 282, 4),
  CrewMember.pear: CrewCardSpot(272, 274, -6),
  CrewMember.round: CrewCardSpot(330, 278, 9),
};

const imposterSpot = CrewSpot(194, 272, 1.06, 0);
const imposterCardSpot = CrewCardSpot(192, 258, -4);

/// How far the imposter sinks and its card rises when it hides.
const imposterSink = 26.0;
const imposterCardRise = 34.0;

/// Extra tilt of the imposter's card while everyone stares at it.
const imposterStareTilt = 11.0;

const _dir = 'assets/images/crew';

/// Every picture of the scene, for precaching and for tests.
final List<String> crewSceneAssets = [
  for (final who in ['tall', 'box', 'round', 'pear'])
    for (final pose in ['calm', 'look', 'shock']) '$_dir/${who}_$pose.png',
  for (final pose in ['calm', 'watched', 'panic', 'hide'])
    '$_dir/imposter_$pose.png',
  '$_dir/card_word.png',
  '$_dir/card_imposter.png',
];
