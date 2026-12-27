import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/views/album_view.dart';
import 'package:guess_party/features/season/presentation/views/road_view.dart';
import 'package:guess_party/features/season/presentation/views/season_view.dart';

import '../helpers/season_fakes.dart';
import 'theme_gallery_support.dart';

const _shots = 'build/season-shots';

/// The three season pages in the state of the approved drawings: 13 steps,
/// 166 coins, the mummy owned, and the Pharaohs complete in the album.
void addSeasonScreens() {
  galleryShot('season-road', (t, light) => _road(t, light), dir: _shots);
  galleryShot('season-shop', (t, light) => _shop(t, light), dir: _shots);
  galleryShot('season-album', (t, light) => _album(t, light), dir: _shots);
}

Future<void> _page(
  WidgetTester tester,
  bool light,
  SeasonSnapshot snapshot,
  Widget page, {
  bool still = true,
  Size size = galleryPhone,
}) async {
  galleryView(tester, size: size);
  final season = await loadedSeason(FakeSeasonRepository.answering(snapshot));
  addTearDown(() => tester.runAsync(season.close));
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: still);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  if (!still) await _seedCat(tester);
  await tester.pumpWidget(
    galleryApp(light, BlocProvider.value(value: season, child: page)),
  );
  await tester.pump();
}

/// Frame 0 of the moving cat, put where Image.asset looks for it: the
/// animation itself cannot be decoded on the test clock.
Future<void> _seedCat(WidgetTester tester) async {
  await tester
      .runAsync(() async {
        final data = await rootBundle.load(SeasonArt.animatedCat);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = (await codec.getNextFrame()).image;
        final key = await const AssetImage(SeasonArt.animatedCat).obtainKey(
          ImageConfiguration(bundle: rootBundle, devicePixelRatio: 1),
        );
        PaintingBinding.instance.imageCache.putIfAbsent(
          key,
          () => OneFrameImageStreamCompleter(
            SynchronousFuture(ImageInfo(image: frame)),
          ),
        );
      })
      .timeout(const Duration(seconds: 20));
}

Future<void> _road(WidgetTester tester, bool light) => _page(
  tester,
  light,
  seasonSnapshot(),
  RoadView(userId: 'u1', name: 'شوقي', avatarId: 'a07', onOpenSeason: () {}),
  // Motion allowed: the cat of the drawing, not the still avatar.
  still: false,
);

Future<void> _shop(WidgetTester tester, bool light) => _page(
  tester,
  light,
  seasonSnapshot(),
  const SeasonView(userId: 'u1', name: 'شوقي', avatarId: 'a07'),
  // The approved drawing is a whole page: 390 x 1020.
  size: const Size(390, 1020),
);

Future<void> _album(WidgetTester tester, bool light) => _page(
  tester,
  light,
  seasonSnapshot(
    owned: {'mummy', 'hippo', 'croc', 'pyramid', 'cat', 'royal'},
    steps: 30,
    completedAt: DateTime.utc(2027, 1, 25),
  ),
  const AlbumView(userId: 'u1', name: 'شوقي', avatarId: 'a07'),
  size: const Size(390, 560),
);
