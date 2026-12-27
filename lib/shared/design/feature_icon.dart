import 'package:flutter/widgets.dart';

/// The drawn icons of the game: thick outline, flat colour. One per feature,
/// so the same thing always has the same picture.
enum GameFeature {
  stats,
  cup,
  target,
  friends,
  store,
  words,
  medal,
  shield,
  clock,
  mask,
  settings,
  door,
  sound,
  vibration,
  moon,
  globe,
  gamepad,
  lock,
  noads,
  flag,
  search,
  update,
  frame;

  String get asset => 'assets/icons/feature/$name.png';
}

/// Decoration next to a label: screen readers skip it.
class FeatureIcon extends StatelessWidget {
  const FeatureIcon(this.feature, {super.key, this.size = 32});

  final GameFeature feature;
  final double size;

  @override
  Widget build(BuildContext context) => Image.asset(
    feature.asset,
    width: size,
    height: size,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
    // The arrow leaves in the reading direction.
    matchTextDirection: feature == GameFeature.door,
  );
}
