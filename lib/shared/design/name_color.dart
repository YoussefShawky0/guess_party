import 'package:flutter/painting.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// The colour a player's name is drawn in (`players.name_color`). The name is
/// the id that gets stored.
enum NameColor {
  /// The normal text colour of the surface.
  none,

  /// Step 10 of a season's month road.
  gold;

  /// Null, or an id this build does not know, becomes [none].
  static NameColor fromId(String? id) =>
      values.firstWhere((color) => color.name == id, orElse: () => none);

  /// Gold for a light surface: the bright gold would not be readable there.
  static const goldOnLight = Color(0xFF7A5000);

  static const _readable = 4.5;

  /// The colour for a name drawn on [background], or null to keep the normal
  /// text colour. Chosen by the real background, so a coloured card is judged
  /// as well as a light or dark page: the bright gold unless the dark one
  /// reads better and the bright one is under 4.5:1.
  Color? on(Color background) => switch (this) {
    none => null,
    gold =>
      _readable <= contrast(AppColors.rewardGold, background) ||
              contrast(goldOnLight, background) <
                  contrast(AppColors.rewardGold, background)
          ? AppColors.rewardGold
          : goldOnLight,
  };

  /// The WCAG contrast ratio of two opaque colours.
  static double contrast(Color a, Color b) {
    final light = a.computeLuminance();
    final dark = b.computeLuminance();
    final high = light > dark ? light : dark;
    final low = light > dark ? dark : light;
    return (high + .05) / (low + .05);
  }
}
