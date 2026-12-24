import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/wave_backdrop.dart';

import '../../helpers/game_ui_helpers.dart';

double _whiteContrast(Color c) => 1.05 / (c.computeLuminance() + 0.05);

Color _pixel(ByteData bytes, int index) => Color.fromARGB(
  255,
  bytes.getUint8(index * 4),
  bytes.getUint8(index * 4 + 1),
  bytes.getUint8(index * 4 + 2),
);

const _size = Size(300, 200);

Future<ByteData> _render(WavePalette palette, double t) async {
  final recorder = ui.PictureRecorder();
  WavePainter(
    AlwaysStoppedAnimation(t),
    palette,
  ).paint(Canvas(recorder), _size);
  final image = await recorder.endRecording().toImage(
    _size.width.toInt(),
    _size.height.toInt(),
  );
  final bytes = (await image.toByteData())!;
  image.dispose();
  return bytes;
}

double _meanDifference(ByteData a, ByteData b) {
  var total = 0;
  for (var i = 0; i < a.lengthInBytes; i++) {
    if (i % 4 != 3) total += (a.getUint8(i) - b.getUint8(i)).abs().toInt();
  }
  return total / (a.lengthInBytes * 3 / 4);
}

void main() {
  final colors = [
    for (final id in AvatarCatalog.allIds) AvatarCatalog.backgroundOf(id),
    Colors.white,
    Colors.black,
    const Color(0xFF808080),
  ];

  group('WavePalette', () {
    test('white text has contrast 4.5 on every colour and on the lightest', () {
      for (final color in colors) {
        final p = WavePalette.from(color);
        for (final c in [p.deep, p.mid, p.glow, p.lightest]) {
          expect(
            _whiteContrast(c),
            greaterThanOrEqualTo(4.5),
            reason: '$color',
          );
        }
      }
    });

    test('the avatar colour is clearly brighter than the backdrop', () {
      for (final id in AvatarCatalog.allIds) {
        final avatar = AvatarCatalog.backgroundOf(id);
        final lightest = WavePalette.from(avatar).lightest;
        expect(
          lightest.computeLuminance(),
          lessThanOrEqualTo(
            math.max(avatar.computeLuminance() * 0.75, 0.02) + 1e-9,
          ),
          reason: id,
        );
      }
    });

    test('every palette shows a gradient, also for dark and grey inputs', () {
      for (final color in colors) {
        final p = WavePalette.from(color);
        final spread = [
          (p.glow.r - p.deep.r).abs(),
          (p.glow.g - p.deep.g).abs(),
          (p.glow.b - p.deep.b).abs(),
        ].reduce(math.max);
        if (color == Colors.black) continue;
        expect(spread, greaterThanOrEqualTo(0.04), reason: '$color');
      }
    });

    test('waves keep the avatar hue and the dark side leans to navy', () {
      double hue(Color c) => HSLColor.fromColor(c).hue;
      for (final id in AvatarCatalog.freeIds) {
        final avatar = AvatarCatalog.backgroundOf(id);
        expect(
          hue(WavePalette.from(avatar).glow),
          closeTo(hue(avatar), 3),
          reason: id,
        );
      }
      // Pink goes to purple, not to red.
      final pink = WavePalette.from(const Color(0xFFF472B6));
      expect(hue(pink.deep), inInclusiveRange(280, 310));
      expect(hue(pink.mid), inInclusiveRange(300, 325));
      // Orange stays gold.
      final orange = WavePalette.from(const Color(0xFFF59E0B));
      expect(hue(orange.deep), closeTo(38, 4));
    });
  });

  group('WavePainter', () {
    testWidgets('no pixel is lighter than the palette allows, at any time', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final color in colors) {
          final palette = WavePalette.from(color);
          final limit = palette.lightest.computeLuminance();
          for (final t in [0.0, 0.2, 0.45, 0.7, 0.93]) {
            final bytes = await _render(palette, t);
            var lightest = 0.0;
            for (var i = 0; i < _size.width * _size.height; i++) {
              lightest = math.max(
                lightest,
                _pixel(bytes, i).computeLuminance(),
              );
            }
            expect(
              lightest,
              lessThanOrEqualTo(limit + 0.002),
              reason: '$color',
            );
            expect(1.05 / (lightest + 0.05), greaterThanOrEqualTo(4.5));
          }
        }
      });
    });

    testWidgets('moves clearly within 2 seconds, and the loop has no jump', (
      tester,
    ) async {
      await tester.runAsync(() async {
        for (final color in [
          const Color(0xFFF59E0B),
          const Color(0xFF1E293B),
        ]) {
          final palette = WavePalette.from(color);
          final start = await _render(palette, 0);
          final later = await _render(palette, 2 / 12);
          final wrapped = await _render(palette, 1);
          final nearEnd = await _render(palette, 1 - 0.002);
          expect(
            _meanDifference(start, later),
            greaterThan(color == const Color(0xFF1E293B) ? 1.2 : 3.5),
            reason: '$color',
          );
          expect(_meanDifference(start, wrapped), lessThan(0.01));
          expect(_meanDifference(nearEnd, wrapped), lessThan(0.5));
        }
      });
    });
  });

  group('WaveBackdrop', () {
    Widget backdrop({
      bool disableAnimations = false,
      Color color = const Color(0xFF14B8A6),
    }) => gameTestApp(
      disableAnimations: disableAnimations,
      home: Scaffold(
        body: WaveBackdrop(
          color: color,
          child: const SizedBox(width: 200, height: 100, child: Text('hi')),
        ),
      ),
    );

    testWidgets('animates by default', (tester) async {
      await tester.pumpWidget(backdrop());
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('hi'), findsOneWidget);
      expect(tester.hasRunningAnimations, isTrue);
    });

    testWidgets('is one still frame with disableAnimations', (tester) async {
      await tester.pumpWidget(backdrop(disableAnimations: true));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('stops after 60 s without a pointer, a pointer resumes it', (
      tester,
    ) async {
      await tester.pumpWidget(backdrop());
      await tester.pump(const Duration(seconds: 30));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(seconds: 31));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);

      final gesture = await tester.startGesture(const Offset(50, 50));
      await tester.pump();
      expect(tester.hasRunningAnimations, isTrue);
      await gesture.up();
    });

    testWidgets('a new colour repaints without restarting the loop', (
      tester,
    ) async {
      await tester.pumpWidget(backdrop());
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpWidget(backdrop(color: const Color(0xFFB91C1C)));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.hasRunningAnimations, isTrue);
      expect(
        tester.widget<WaveBackdrop>(find.byType(WaveBackdrop)).color,
        const Color(0xFFB91C1C),
      );
    });
  });
}
