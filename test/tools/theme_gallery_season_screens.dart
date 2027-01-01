import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/victory_move.dart';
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
  // The approved dance: the rest pose (reduced motion) and a moment of the
  // loop, 1.5 s into it.
  galleryShot(
    'season-dance-still',
    (t, light) => _dance(t, light, still: true),
    dir: _shots,
  );
  // Shared first places: the dancer takes the middle, the others stay first.
  galleryShot(
    'season-dance-tie-two',
    (t, light) => _dance(
      t,
      light,
      still: true,
      scores: const {'a': 60, 'b': 60, 'c': 10},
    ),
    dir: _shots,
  );
  galleryShot(
    'season-dance-tie-three',
    (t, light) => _dance(
      t,
      light,
      still: true,
      scores: const {'a': 60, 'b': 60, 'c': 60},
    ),
    dir: _shots,
  );
  galleryShot(
    'season-dance-moving',
    (t, light) => _dance(t, light, still: false),
    dir: _shots,
  );
}

/// The leaderboard of the approved dance picture: Shawky, 60 points, wearing
/// the Pharaohs pyramid, and two friends behind him.
Future<void> _dance(
  WidgetTester tester,
  bool light, {
  required bool still,
  Map<String, int> scores = const {'a': 60, 'b': 40, 'c': 10},
}) async {
  galleryView(tester);
  tester.platformDispatcher.accessibilityFeaturesTestValue =
      FakeAccessibilityFeatures(disableAnimations: still);
  addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  Player seat(String id, String name, String avatar, {bool winner = false}) =>
      Player(
        id: id,
        roomId: 'room',
        userId: 'u-$id',
        username: name,
        score: 0,
        isHost: winner,
        avatarId: avatar,
        nameColor: winner ? NameColor.gold : NameColor.none,
        victoryMove: winner ? VictoryMove.pyramid : VictoryMove.none,
      );
  await tester.pumpWidget(
    galleryApp(
      light,
      GameOverView(
        players: [
          seat('a', 'شوقي', 'a07', winner: true),
          seat('b', 'كريم', 'a19'),
          seat('c', 'زياد', 'a05'),
        ],
        playerScores: scores,
        gameMode: 'online',
      ),
    ),
  );
  await tester.pump();
  if (!still) {
    // The podium has risen and the dance has started; the gallery then adds
    // 1.5 s, which is a little under one loop in.
    await tester.pump(const Duration(milliseconds: 1300));
    await tester.pump(const Duration(milliseconds: 16));
  }
}

Future<void> pumpSeasonPage(
  WidgetTester tester,
  bool light,
  SeasonSnapshot snapshot,
  Widget page, {
  bool still = true,
  Size? size,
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

Future<void> _road(WidgetTester tester, bool light) => pumpSeasonPage(
  tester,
  light,
  seasonSnapshot(),
  RoadView(userId: 'u1', name: 'شوقي', avatarId: 'a07', onOpenSeason: () {}),
  // Motion allowed: the cat of the drawing, not the still avatar.
  still: false,
);

Future<void> _shop(WidgetTester tester, bool light) => pumpSeasonPage(
  tester,
  light,
  seasonSnapshot(),
  const SeasonView(userId: 'u1', name: 'شوقي', avatarId: 'a07'),
  // The approved drawing is a whole page: 390 x 1020.
  size: const Size(390, 1020),
);

Future<void> _album(WidgetTester tester, bool light) => pumpSeasonPage(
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
