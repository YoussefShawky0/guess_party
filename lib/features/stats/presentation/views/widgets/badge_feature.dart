import 'package:guess_party/features/stats/domain/badges.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// The drawn icon of each badge.
extension BadgeFeature on BadgeId {
  GameFeature get feature => switch (this) {
    BadgeId.firstGame => GameFeature.flag,
    BadgeId.regular => GameFeature.gamepad,
    BadgeId.veteran => GameFeature.medal,
    BadgeId.champion => GameFeature.cup,
    BadgeId.masterOfDisguise => GameFeature.mask,
    BadgeId.detective => GameFeature.search,
  };
}
