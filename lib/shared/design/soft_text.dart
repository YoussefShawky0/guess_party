import 'package:flutter/material.dart';
import 'package:guess_party/core/theme/app_theme.dart';

/// The light second line under a title, and small captions: the game font at
/// normal weight. Titles are heavy, so this line must be light, or the two
/// compete.
TextStyle softText(
  BuildContext context, {
  double size = 13,
  int weight = 400,
  Color? color,
}) {
  final dark = Theme.of(context).brightness == Brightness.dark;
  return TextStyle(
    fontFamily: AppTheme.headingFontFamily,
    fontSize: size,
    height: 1.4,
    fontWeight: FontWeight(weight),
    fontVariations: [FontVariation('wght', weight.toDouble())],
    color: color ?? (dark ? const Color(0xFFB9C6D8) : const Color(0xFF3A4C66)),
  );
}
