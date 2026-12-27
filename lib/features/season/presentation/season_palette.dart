import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The fixed colours of the season drawings. Coloured stages, chips and
/// cards keep them in both themes; text on the page itself uses
/// [AppColors.of] instead.
abstract final class SeasonPalette {
  static const ink = Color(0xFF0A1929);
  static const gold = Color(0xFFF5B83D);
  static const goldEdge = Color(0xFFB7811A);
  static const navy = Color(0xFF112D4E);
  static const blueChip = Color(0xFF1C4D8D);
  static const blueChipEdge = Color(0xFF123660);

  /// Gold text on the page: bright on dark, deep amber on light, where the
  /// bright gold would not be readable.
  static Color goldText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? gold
      : AppColors.warningOnLight;

  /// "Yours": green that reads on either page.
  static Color ownedText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFF4ADE80)
      : AppColors.stageInnocent;
}

/// [softText] with the line height of the drawings (1.35), so that the pages
/// measure the same as the approved pictures.
TextStyle seasonText(
  BuildContext context, {
  double size = 13,
  int weight = 400,
  Color? color,
}) => softText(
  context,
  size: size,
  weight: weight,
  color: color,
).copyWith(height: 1.35);
