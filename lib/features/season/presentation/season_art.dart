import 'package:flutter/material.dart';
import 'package:guess_party/features/season/domain/season_catalog.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// The pictures and words of the seasons this build knows (see
/// [SeasonCatalog]). Nothing here is reached for a season that was left out
/// when the answer was read.
abstract final class SeasonArt {
  static const _folder = 'assets/images/season';
  static const coin = '$_folder/coin.png';
  static const bag = '$_folder/bag.png';
  static const pyramid = '$_folder/pyramid.png';
  static const pharaohsScene = '$_folder/pharaohs.png';
  static const animatedCat = '$_folder/cat.webp';

  static String name(AppLocalizations l10n, String seasonId) =>
      switch (seasonId) {
        SeasonCatalog.pharaohs => l10n.seasonPharaohsName,
        _ => seasonId,
      };

  /// The short name on an album card.
  static String shortName(AppLocalizations l10n, String seasonId) =>
      switch (seasonId) {
        SeasonCatalog.pharaohs => l10n.seasonPharaohsShort,
        _ => seasonId,
      };

  static String itemName(AppLocalizations l10n, String itemId) =>
      switch (itemId) {
        'mummy' => l10n.seasonItemMummy,
        'hippo' => l10n.seasonItemHippo,
        'croc' => l10n.seasonItemCroc,
        'pyramid' => l10n.seasonItemPyramid,
        'cat' => l10n.seasonItemCat,
        'royal' => l10n.seasonFrameRoyal,
        _ => itemId,
      };

  /// The colour of the season's card in the album.
  static Color albumCard(String seasonId) => switch (seasonId) {
    SeasonCatalog.pharaohs => const Color(0xFF6D2A7E),
    _ => const Color(0xFF1E2F6B),
  };

  /// "Starts 1 January": the Cairo day of [day], in words of the locale.
  static String startsOn(AppLocalizations l10n, DateTime day) =>
      l10n.seasonStartsOn(day.day, day.month.toString());
}
