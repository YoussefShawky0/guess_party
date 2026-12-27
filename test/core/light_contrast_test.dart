import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';

import '../helpers/contrast.dart';

/// The colour pairs of the light theme that were unreadable, and the dark
/// colours of the same spots, which must not move.
void main() {
  const light = AppColorsTheme.light;
  const dark = AppColorsTheme.dark;

  // Text, its background and the least contrast it needs (small text 4.5,
  // large text 3).
  final lightPairs = <String, (Color, Color, double)>{
    'friend code': (AppColors.textDark, light.cardBg, 4.5),
    'friend code label': (light.textSecondary, light.cardBg, 4.5),
    'innocent role text': (
      AppColors.stageInnocent,
      over(AppColors.success.withValues(alpha: .12), light.surface),
      4.5,
    ),
    'imposter role text': (
      AppColors.imposterCardBg,
      over(AppColors.error.withValues(alpha: .12), light.surface),
      4.5,
    ),
    'round gain': (AppColors.stageInnocent, light.background, 4.5),
    'name missing hint': (AppColors.warningOnLight, light.background, 4.5),
    'cup rank': (light.textPrimary, light.surface, 4.5),
    'frame caption': (light.textSecondary, light.surface, 4.5),
    'season gold text on a card': (
      AppColors.warningOnLight,
      light.surface,
      4.5,
    ),
    'season gold text on the page': (
      AppColors.warningOnLight,
      light.background,
      4.5,
    ),
    'season "yours"': (AppColors.stageInnocent, light.surface, 4.5),
    'muted text on card': (light.textMuted, light.cardBg, 4.5),
    'character card subtext': (
      light.characterCardSubtext,
      light.characterCardBg,
      4.5,
    ),
    'bubble text': (light.textPrimary, light.cardBg, 4.5),
    'bubble name and quote': (light.textSecondary, light.cardBg, 4.5),
    'question label': (AppColors.warningOnLight, light.cardBg, 4.5),
    'composer prompt': (light.textSecondary, light.cardBg, 4.5),
    'composer field text': (light.textPrimary, light.inputFill, 4.5),
    'composer hint': (light.textSecondary, light.inputFill, 4.5),
  };

  group('light theme contrast', () {
    lightPairs.forEach((name, pair) {
      final (text, background, least) = pair;
      test(name, () {
        expect(
          contrastOf(text, background),
          greaterThanOrEqualTo(least),
          reason: '$name is too faint',
        );
      });
    });
  });

  // The same spots in dark, written out so a change shows in review.
  final darkColours = <String, (Color, int)>{
    'text primary': (dark.textPrimary, 0xFFF9F7F7),
    'text secondary': (dark.textSecondary, 0xFFDBE2EF),
    'text muted': (dark.textMuted, 0xFFBDE8F5),
    'character card subtext': (dark.characterCardSubtext, 0xFFDBE2EF),
    'card': (dark.cardBg, 0xFF112D4E),
    'input fill': (dark.inputFill, 0xFF1C4D8D),
    'gold': (AppColors.rewardGold, 0xFFF5B83D),
    'success': (AppColors.success, 0xFF22C55E),
    'warning': (AppColors.warning, 0xFFF59E0B),
    'friend code label': (AppColors.info, 0xFF3F72AF),
    'composer': (AppColors.talkComposer, 0xFF0F2540),
    'composer hint': (AppColors.talkInputHint, 0xFF8EA3BB),
    'quote': (AppColors.talkQuote, 0xFFB9C6D8),
  };

  group('dark theme colours of the same spots', () {
    darkColours.forEach((name, pair) {
      test(name, () => expect(pair.$1, Color(pair.$2)));
    });
  });
}
