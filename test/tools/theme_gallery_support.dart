import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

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
const galleryPhone = Size(390, 844);
const galleryLocale = Locale('ar');

/// Puts one screen on the test view in the given theme.
typedef GalleryPump = Future<void> Function(WidgetTester tester, bool light);

ThemeData galleryTheme(bool light) =>
    light ? AppTheme.lightTheme : AppTheme.darkTheme;

/// Fonts, icons and every picture of the app, once. Call from `setUpAll`.
Future<void> loadGalleryAssets() async {
  await loadGameFonts();
  await _loadIconFont();
  await _precacheAssets();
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

Future<void> _precacheAssets() async {
  PaintingBinding.instance.imageCache
    ..maximumSize = 5000
    ..maximumSizeBytes = 1 << 30;
  final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
  final config = ImageConfiguration(bundle: rootBundle, devicePixelRatio: 1);
  final paths = manifest.listAssets().where((p) => p.endsWith('.png'));
  await Future.wait([
    for (final path in paths) _resolve(AssetImage(path), config),
    // The category pictures are decoded small, at the widths the screens ask.
    for (final path in paths.where((p) => p.contains('/category/')))
      for (final width in [44, 134, 224])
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
void galleryView(WidgetTester tester, {Size size = galleryPhone}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
  tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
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
void galleryShot(
  String name,
  GalleryPump pump, {
  String dir = 'build/theme-gallery',
}) {
  testWidgets(name, (tester) async {
    final shots = <ui.Image>[];
    for (final light in [true, false]) {
      // A fresh tree: an open sheet or a theme fade must not leak across.
      await tester.pumpWidget(const SizedBox.shrink());
      await pump(tester, light);
      // Entry animations are done in both pictures, so they compare fairly.
      await tester.pump(const Duration(milliseconds: 1500));
      expect(tester.takeException(), isNull);
      shots.add(await _capture(tester));
    }
    await _writeSideBySide(tester, dir, name, shots[0], shots[1]);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

/// The whole test view as a picture (sheets and dialogs included).
Future<ui.Image> _capture(WidgetTester tester) async {
  final view = tester.binding.renderViews.first;
  final layer = view.debugLayer! as OffsetLayer;
  return (await tester.runAsync(() => layer.toImage(Offset.zero & view.size)))!;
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
    Canvas(recorder)
      ..drawRect(
        Rect.fromLTWH(0, 0, width.toDouble(), light.height.toDouble()),
        Paint()..color = const Color(0xFFDFE5EE),
      )
      ..drawImage(light, Offset.zero, Paint())
      ..drawImage(dark, Offset(light.width + gap.toDouble(), 0), Paint());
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
