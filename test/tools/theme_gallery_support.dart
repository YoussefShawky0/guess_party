import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import '../helpers/game_ui_helpers.dart';

/// Not a test of behaviour: the helpers of `theme_gallery_test.dart`, which
/// draws the real screens in light and dark side by side.
///
/// `GALLERY_ISLAND=1` draws them as an iPhone 16 Pro would show them, with its
/// Dynamic Island on top, to see that nothing sits under it.
bool galleryIsland = Platform.environment['GALLERY_ISLAND'] != null;

/// `iphone_shots_test.dart` turns this on: the size and insets of an iPhone 16
/// Pro, and no island or side-by-side sheet (another script adds those).
bool galleryIphone = false;
Size get galleryPhone => galleryIsland || galleryIphone
    ? const Size(402, 874)
    : const Size(390, 844);
FakeViewPadding get galleryInsets => galleryIsland || galleryIphone
    ? const FakeViewPadding(top: 62, bottom: 34)
    : const FakeViewPadding(top: 24, bottom: 16);

/// The pixel ratio [galleryView] uses unless it is given one.
double galleryScale = 1;
final RRect _island = RRect.fromRectAndRadius(
  const Rect.fromLTWH(138, 14, 126, 37),
  const Radius.circular(19),
);

/// Arabic, unless `store_shots_test.dart` asks for another language.
Locale galleryLocale = const Locale('ar');

/// Puts one screen on the test view in the given theme.
typedef GalleryPump = Future<void> Function(WidgetTester tester, bool light);

ThemeData galleryTheme(bool light) =>
    light ? AppTheme.lightTheme : AppTheme.darkTheme;

/// Fonts, icons and every picture of the app, once. Call from `setUpAll`.
Future<void> loadGalleryAssets({double scale = 1}) async {
  await loadGameFonts();
  await _loadIconFont();
  await _precacheAssets(scale);
  // The "DEBUG" ribbon is not part of the screens.
  WidgetsApp.debugAllowBannerOverride = false;
}

/// The Material icons, from the Flutter SDK: without them the shots show boxes.
Future<void> _loadIconFont() async {
  final root = Platform.environment['FLUTTER_ROOT']!;
  final fonts = Directory('$root/bin/cache/artifacts/material_fonts');
  final icons = fonts.listSync().whereType<File>().firstWhere(
    (f) => f.path.toLowerCase().endsWith('materialicons-regular.otf'),
  );
  final bytes = ByteData.sublistView(icons.readAsBytesSync());
  await (FontLoader('MaterialIcons')..addFont(Future.value(bytes))).load();
}

Future<void> _precacheAssets(double scale) async {
  PaintingBinding.instance.imageCache
    ..maximumSize = 5000
    ..maximumSizeBytes = 1 << 30;
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final config = ImageConfiguration(
    bundle: rootBundle,
    devicePixelRatio: scale,
  );
  final paths = manifest.listAssets().where((p) => p.endsWith('.png'));
  await Future.wait([
    for (final path in paths) _resolve(AssetImage(path), config),
    // The category pictures are decoded small, at the widths the screens ask:
    // the strip and the table scene (times the pixel ratio), and the grid.
    for (final path in paths.where((p) => p.contains('/category/')))
      for (final width in [
        (44 * scale).ceil(),
        (116 * 1.15 * scale).ceil(),
        224,
      ])
        _resolve(ResizeImage(AssetImage(path), width: width), config),
  ]);
}

Future<void> _resolve(ImageProvider provider, ImageConfiguration config) {
  final done = Completer<void>();
  final stream = provider.resolve(config);
  late final ImageStreamListener listener;
  void finish() {
    stream.removeListener(listener);
    if (!done.isCompleted) done.complete();
  }

  listener = ImageStreamListener(
    (_, _) => finish(),
    onError: (_, _) => finish(),
  );
  stream.addListener(listener);
  return done.future;
}

/// A phone-sized view, with the status bar and gesture bar insets of a phone.
/// [scale] is the device pixel ratio; the view keeps its logical size.
void galleryView(WidgetTester tester, {Size? size, double? scale}) {
  scale ??= galleryScale;
  final insets = FakeViewPadding(
    top: galleryInsets.top * scale,
    bottom: galleryInsets.bottom * scale,
  );
  tester.view.physicalSize = (size ?? galleryPhone) * scale;
  tester.view.devicePixelRatio = scale;
  tester.view.padding = insets;
  tester.view.viewPadding = insets;
  addTearDown(tester.view.reset);
}

/// A routerless app in Arabic with the real theme, texts and feedback.
Widget galleryApp(bool light, Widget home) =>
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp(
        theme: galleryTheme(light),
        locale: galleryLocale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: home,
      ),
    );

/// Registers a picture: [pump] runs once per theme.
void galleryShot(String name, GalleryPump pump, {String? dir}) {
  final folder =
      dir ?? (galleryIsland ? 'build/island-gallery' : 'build/theme-gallery');
  testWidgets(name, (tester) async {
    final shots = <ui.Image>[];
    // The island pictures are drawn as an iPhone would draw them.
    if (galleryIsland) debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      for (final light in [true, false]) {
        // A fresh tree: an open sheet or a theme fade must not leak across.
        await tester.pumpWidget(const SizedBox.shrink());
        await pump(tester, light);
        // Entry animations are done in both pictures, so they compare fairly.
        await tester.pump(const Duration(milliseconds: 1500));
        expect(tester.takeException(), isNull);
        shots.add(await galleryCapture(tester));
      }
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
    await _writeSideBySide(tester, folder, name, shots[0], shots[1]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

/// The whole test view as a picture (sheets and dialogs included), one image
/// pixel per physical pixel.
Future<ui.Image> galleryCapture(WidgetTester tester) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() => layer.toImage(view.paintBounds)))!;
}

Future<void> _writeSideBySide(
  WidgetTester tester,
  String dir,
  String name,
  ui.Image light,
  ui.Image dark,
) async {
  await tester.runAsync(() async {
    const gap = 24;
    final width = light.width + gap + dark.width;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), light.height.toDouble()),
        Paint()..color = const Color(0xFFDFE5EE),
      )
      ..drawImage(light, Offset.zero, Paint())
      ..drawImage(dark, Offset(light.width + gap.toDouble(), 0), Paint());
    if (galleryIsland) {
      canvas
        ..drawRRect(_island, Paint())
        ..drawRRect(
          _island.shift(Offset(light.width + gap.toDouble(), 0)),
          Paint(),
        );
    }
    final sheet = await recorder.endRecording().toImage(width, light.height);
    final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
    final file = File('$dir/$name.png');
    file.parent.createSync(recursive: true);
    file.writeAsBytesSync(bytes!.buffer.asUint8List());
    sheet.dispose();
    light.dispose();
    dark.dispose();
  });
}
