import 'package:guess_party/features/stats/domain/badges.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// The drawn icon of each badge. The set has no flag or magnifying glass, so
/// these are the closest pictures.
extension BadgeFeature on BadgeId {
  GameFeature get feature => switch (this) {
    BadgeId.firstGame => GameFeature.door,
    BadgeId.regular => GameFeature.clock,
    BadgeId.veteran => GameFeature.medal,
    BadgeId.champion => GameFeature.cup,
    BadgeId.masterOfDisguise => GameFeature.mask,
    BadgeId.detective => GameFeature.target,
  };
}
