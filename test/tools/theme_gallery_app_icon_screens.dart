import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/features/home/presentation/views/app_icon_view.dart';

import '../helpers/app_icon_fakes.dart';
import 'theme_gallery_support.dart';

const _shots = 'build/app-icon-shots';
const _tall = Size(390, 900);

/// The App icon page next to its approved drawing: classic in use, and the
/// player looking at a free icon or at one of the Mystery Collection.
void addAppIconScreens() {
  galleryShot(
    'app-icon-sunset',
    (t, light) => _page(t, light, LauncherIcon.sunset),
    dir: _shots,
  );
  galleryShot(
    'app-icon-night',
    (t, light) => _page(t, light, LauncherIcon.night),
    dir: _shots,
  );
}

Future<void> _page(
  WidgetTester tester,
  bool light,
  LauncherIcon selected,
) async {
  galleryView(tester, size: _tall);
  // The pictures are decoded at the sizes the page asks, which the gallery's
  // own cache does not hold.
  await tester.runAsync(() async {
    for (final icon in LauncherIcon.values) {
      for (final width in [76, 122]) {
        await _decode(ResizeImage(AssetImage(icon.asset), width: width));
      }
    }
  });
  await tester.pumpWidget(
    galleryApp(light, AppIconView(service: FakeAppIconService())),
  );
  await tester.pump();
  final tile = find.byKey(Key('app-icon-tile-${selected.name}'));
  await tester.tap(tile);
  await tester.pump();
}

Future<void> _decode(ImageProvider provider) {
  final done = Completer<void>();
  final stream = provider.resolve(ImageConfiguration.empty);
  stream.addListener(
    ImageStreamListener(
      (_, _) => done.complete(),
      onError: (_, _) => done.complete(),
    ),
  );
  return done.future;
}
