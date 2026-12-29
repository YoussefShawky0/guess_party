import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'crew_scene_art.dart';

// iOS reports only the top inset. From 55 up the phone has a Dynamic Island,
// whose lower edge is 11 above the inset's end; the cord starts 5 behind it.
const _islandInset = 55.0;
const _islandGap = 11.0;
const _cordTuck = 5.0;

/// Where the cord of a lamp starts, from the top of the screen: under the
/// Dynamic Island on iPhones that have one, so the island does not cut it;
/// 0 elsewhere.
double lampHangTop(double topInset) =>
    defaultTargetPlatform == TargetPlatform.iOS && topInset >= _islandInset
    ? topInset - _islandGap - _cordTuck
    : 0;

/// Where everything of the scene stands on a canvas of any size.
///
/// The lamp hangs from the top, the crew and table are anchored to the bottom
/// of the scene area, and the sky between them takes whatever height is left.
/// The drawing is 1.06 times the screen width, so the crew at the edges are
/// cut a little, as in the approved picture; short screens make it smaller.
@immutable
class CrewFrame {
  const CrewFrame._({
    required this.size,
    required this.topInset,
    required this.scale,
  });

  factory CrewFrame.fit(Size size, double topInset) {
    final byWidth =
        math.min(size.width, _widest) * _widthBoost / crewSceneWidth;
    final byHeight = (size.height - topInset - _lampRoom) / _artRoom;
    return CrewFrame._(
      size: size,
      topInset: topInset,
      scale: math.max(_smallest, math.min(byWidth, byHeight)),
    );
  }

  static const _widest = 600.0;
  static const _widthBoost = 1.06;
  // Room the lamp needs above the crew, and the height the crew takes below
  // it (372 units of the drawing, less the empty sky at the top of it).
  static const _lampRoom = 30.0;
  static const _artRoom = 349.0;
  static const _smallest = .3;

  /// The least height the scene keeps: the status bar and the row of the
  /// settings button. Below it Home scrolls; above it the crew take what is
  /// left, clipped at the top, so the buttons stay on screen as long as they
  /// fit.
  static double minHeight(double topInset) => topInset + 56;

  final Size size;
  final double topInset;

  /// Screen pixels per unit of the drawing.
  final double scale;

  double get dx => (size.width - crewSceneWidth * scale) / 2;

  /// Top of the drawing: it ends at the bottom of the scene area.
  double get top => size.height - crewSceneHeight * scale;

  double get lampScale => scale * 1.085;
  double get lampX => size.width / 2;

  /// Top of the lamp shade, with a bit of cord always showing under the
  /// status bar.
  double get lampTop => topInset + 8 + 14 * lampScale;

  double get hangTop => lampHangTop(topInset);

  /// Where the light cone ends.
  double get coneBottom => top + 322 * scale;

  /// Puts a picture whose anchor ([ax], [ay]) is at ([x], [y]) of the drawing,
  /// tilted by [degrees] and [grow] times bigger.
  Matrix4 place(
    double x,
    double y,
    double degrees,
    double grow,
    double ax,
    double ay,
  ) {
    return Matrix4.identity()
      ..translateByDouble(dx + x * scale, top + y * scale, 0, 1)
      ..rotateZ(degrees * math.pi / 180)
      ..scaleByDouble(grow * scale, grow * scale, 1, 1)
      ..translateByDouble(-ax, -ay, 0, 1);
  }

  @override
  bool operator ==(Object other) =>
      other is CrewFrame &&
      other.size == size &&
      other.topInset == topInset &&
      other.scale == scale;

  @override
  int get hashCode => Object.hash(size, topInset, scale);
}
