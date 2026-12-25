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

/// Maps the drawing to the canvas: [dx] centres it, [top] leaves room for the
/// status bar.
class CrewSceneBackdropPainter extends CustomPainter {
  const CrewSceneBackdropPainter({
    required this.scale,
    required this.dx,
    required this.top,
  });

  final double scale;
  final double dx;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = CrewSceneColors.sky);
    canvas.save();
    canvas.translate(dx, top);
    canvas.scale(scale);

    canvas.drawPath(
      Path()
        ..moveTo(180, 0)
        ..lineTo(-30, 330)
        ..lineTo(390, 330)
        ..close(),
      Paint()..color = CrewSceneColors.cone.withValues(alpha: .45),
    );

    final line = Paint()
      ..color = CrewSceneColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    // The lamp hangs from the top edge, also behind the status bar.
    canvas.drawLine(Offset(180, -top / scale), const Offset(180, 0), line);
    final lamp = Path()
      ..moveTo(150, 0)
      ..lineTo(210, 0)
      ..lineTo(226, 30)
      ..lineTo(134, 30)
      ..close();
    canvas.drawPath(lamp, Paint()..color = CrewSceneColors.lamp);
    canvas.drawPath(lamp, line);
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(180, 32), width: 56, height: 16),
      Paint()..color = CrewSceneColors.bulb,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(CrewSceneBackdropPainter old) =>
      old.scale != scale || old.dx != dx || old.top != top;
}

/// The table in front of the bodies. Its top edge runs flat past the drawing
/// so it fills a wide screen.
class CrewSceneTablePainter extends CustomPainter {
  const CrewSceneTablePainter({
    required this.scale,
    required this.dx,
    required this.top,
  });

  final double scale;
  final double dx;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(dx, top);
    canvas.scale(scale);
    final reach = dx / scale + 40;

    final tableTop = Path()
      ..moveTo(-reach, 268)
      ..lineTo(-20, 268)
      ..quadraticBezierTo(180, 224, 380, 268)
      ..lineTo(360 + reach, 268)
      ..lineTo(360 + reach, crewSceneHeight)
      ..lineTo(-reach, crewSceneHeight)
      ..close();
    canvas.drawPath(tableTop, Paint()..color = CrewSceneColors.table);
    canvas.drawPath(
      tableTop,
      Paint()
        ..color = CrewSceneColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawPath(
      Path()
        ..moveTo(-reach, 280)
        ..lineTo(0, 280)
        ..quadraticBezierTo(180, 240, 360, 280)
        ..lineTo(360 + reach, 280),
      Paint()
        ..color = CrewSceneColors.cone.withValues(alpha: .6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(CrewSceneTablePainter old) =>
      old.scale != scale || old.dx != dx || old.top != top;
}
