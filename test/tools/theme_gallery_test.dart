import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../helpers/home_view_harness.dart';
import 'theme_gallery_app_icon_screens.dart';
import 'theme_gallery_game_screens.dart';
import 'theme_gallery_home_screens.dart';
import 'theme_gallery_room_screens.dart';
import 'theme_gallery_season_screens.dart';
import 'theme_gallery_support.dart';
import 'theme_gallery_update_screen.dart';

/// Not a test of behaviour: it draws the real screens in Arabic at 390x844,
/// light on the left and dark on the right, into
/// `build/theme-gallery/<name>.png`, so a person can judge the light theme by
/// eye. Run it with `THEME_GALLERY=1`.
void main() {
  setUpAll(loadGalleryAssets);

  group(
    'theme gallery',
    skip: Platform.environment['THEME_GALLERY'] == null,
    () {
      galleryShot(
        '01-home',
        (tester, light) => pumpHome(
          tester,
          size: galleryPhone,
          topInset: galleryInsets.top,
          locale: galleryLocale,
          light: light,
        ),
      );
      addRoomScreens();
      addGameScreens();
      addHomeScreens();
      addSeasonScreens();
      addAppIconScreens();
      addUpdateScreen();
    },
  );
}
