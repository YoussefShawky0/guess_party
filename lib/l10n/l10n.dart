import 'package:flutter/widgets.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/frame_id.dart';

extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n =>
      Localizations.of<AppLocalizations>(this, AppLocalizations) ??
      AppLocalizationsEn();
}

extension FrameLocalizations on AppLocalizations {
  String frameName(FrameId frame) => switch (frame) {
    FrameId.plain => framePlain,
    FrameId.laurel => frameLaurel,
    FrameId.moon => frameMoon,
    FrameId.crown => frameCrown,
    FrameId.ice => frameIce,
    FrameId.flowers => frameFlowers,
    FrameId.royal => seasonFrameRoyal,
  };
}

extension LauncherIconLocalizations on AppLocalizations {
  String launcherIconName(LauncherIcon icon) => switch (icon) {
    LauncherIcon.classic => appIconClassic,
    LauncherIcon.sunset => appIconSunset,
    LauncherIcon.night => appIconNight,
    LauncherIcon.door => appIconDoor,
    LauncherIcon.face => appIconFace,
    LauncherIcon.shadow => appIconShadow,
    LauncherIcon.lens => appIconLens,
  };
}

extension CategoryLocalizations on AppLocalizations {
  String categoryName(String key, String fallback) => switch (key) {
    'places' => categoryPlaces,
    'animals' => categoryAnimals,
    'football_players' => categoryFootballPlayers,
    'islamic_figures' => categoryIslamicFigures,
    'daily_products' => categoryDailyProducts,
    'foods' => categoryFoods,
    'professions' => categoryProfessions,
    'sports' => categorySports,
    'transport' => categoryTransport,
    'fruits_vegetables' => categoryFruitsVegetables,
    'countries' => categoryCountries,
    'clothes' => categoryClothes,
    _ => fallback,
  };
}
