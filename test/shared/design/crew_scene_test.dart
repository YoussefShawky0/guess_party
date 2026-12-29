import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/shared/design/crew_scene.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/crew_scene_frame.dart';
import 'package:guess_party/shared/design/crew_scene_lamp.dart';
import 'package:guess_party/shared/design/crew_scene_lamp_painters.dart';

import '../../helpers/game_ui_helpers.dart';

class _CountingFeedback extends SilentGameFeedback {
  int taps = 0;

  @override
  Future<void> tapHaptic() async => taps++;
}

const _enTitle = "Who's the Imposter?";

void main() {
  Future<void> pumpScene(
    WidgetTester tester, {
    double width = 390,
    double textScale = 1,
    Locale locale = const Locale('en'),
    bool disableAnimations = false,
    bool tickers = true,
    double topInset = 0,
    Widget? trailing,
    GameFeedback? feedback,
  }) async {
    tester.view.physicalSize = Size(width, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      gameTestApp(
        locale: locale,
        textScale: textScale,
        disableAnimations: disableAnimations,
        feedback: feedback,
        home: Scaffold(
          body: TickerMode(
            enabled: tickers,
            child: Align(
              alignment: Alignment.topCenter,
              child: CrewScene(topInset: topInset, trailing: trailing),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  String poseOf(WidgetTester tester, String key) {
    final image = tester.widget<Image>(
      find.descendant(
        of: find.byKey(Key('crew-$key')),
        matching: find.byType(Image),
      ),
    );
    final name = (image.image as AssetImage).assetName;
    return name.split('/').last.replaceAll('.png', '').split('_').last;
  }

  Rect rectOf(WidgetTester tester, String key) =>
      tester.getRect(find.byKey(Key('crew-$key')));

  /// Pumps in small steps until [done] is true; fails after [limit].
  Future<void> waitFor(
    WidgetTester tester,
    bool Function() done, {
    Duration limit = const Duration(seconds: 12),
  }) async {
    var spent = Duration.zero;
    while (!done()) {
      expect(spent, lessThan(limit), reason: 'the pose never came');
      await tester.pump(const Duration(milliseconds: 50));
      spent += const Duration(milliseconds: 50);
    }
  }

  /// Where the lamp act is, 0..1, read from the lamp painter.
  double lampValue(WidgetTester tester) => tester
      .widgetList<CustomPaint>(find.byType(CustomPaint))
      .map((paint) => paint.painter)
      .whereType<CrewLampPainter>()
      .single
      .lamp
      .act
      .value;

  /// Pumps until the lamp is in its dark hold.
  Future<void> waitForDark(WidgetTester tester) => waitFor(
    tester,
    () => lampValue(tester) > .4 && lampLight(lampValue(tester)) == 0,
  );

  Future<void> waitForCalm(WidgetTester tester) => waitFor(
    tester,
    () =>
        poseOf(tester, 'imposter') == 'calm' &&
        poseOf(tester, 'tall') == 'calm',
    limit: const Duration(seconds: 3),
  );

  testWidgets('every picture of the scene exists', (tester) async {
    for (final asset in [...crewSceneAssets, 'assets/images/crew/group.png']) {
      expect(File(asset).existsSync(), isTrue, reason: asset);
    }
    expect(crewSceneAssets, hasLength(18));
  });

  testWidgets('is calm at first and stays so for 3.9 seconds', (tester) async {
    await pumpScene(tester);
    expect(poseOf(tester, 'imposter'), 'calm');
    expect(poseOf(tester, 'tall'), 'calm');
    expect(poseOf(tester, 'pear'), 'calm');
    await tester.pump(const Duration(milliseconds: 3900));
    expect(poseOf(tester, 'imposter'), 'calm');
    expect(tester.hasRunningAnimations, isFalse);
    expect(lampLight(lampValue(tester)), 1);
  });

  testWidgets('the first act starts after 4 seconds, with the lamp', (
    tester,
  ) async {
    await pumpScene(tester);
    await tester.pump(const Duration(milliseconds: 3900));
    expect(lampValue(tester), 0);
    // The first frame after the timer starts the clock of the lamp.
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 100));
    expect(lampValue(tester), greaterThan(0));
  });

  testWidgets('plays stare, glance and duck, one after the other', (
    tester,
  ) async {
    await pumpScene(tester);
    final calmRect = rectOf(tester, 'imposter');

    // 1. The lamp goes out, then all stare, the imposter panics, the round
    // and the pear are shocked.
    await waitFor(tester, () => poseOf(tester, 'imposter') == 'panic');
    expect(poseOf(tester, 'pear'), 'shock');
    expect(poseOf(tester, 'round'), 'shock');
    expect(poseOf(tester, 'tall'), 'look');
    await waitForCalm(tester);

    // 2. The crew glance at the imposter, who starts to sweat.
    await waitFor(tester, () => poseOf(tester, 'imposter') == 'watched');
    expect(poseOf(tester, 'tall'), 'look');
    expect(poseOf(tester, 'box'), 'look');
    expect(poseOf(tester, 'pear'), 'look');
    await waitForCalm(tester);
    expect(poseOf(tester, 'pear'), 'calm');

    // 3. The imposter ducks behind its card and comes back.
    await waitFor(tester, () => poseOf(tester, 'imposter') == 'hide');
    await tester.pump(const Duration(milliseconds: 300));
    expect(rectOf(tester, 'imposter').top, greaterThan(calmRect.top + 10));
    await waitForCalm(tester);
    await tester.pump(const Duration(milliseconds: 300));
    expect(rectOf(tester, 'imposter').top, closeTo(calmRect.top, 0.5));
  });

  testWidgets('a tap on a blue one hops once with a shock face', (
    tester,
  ) async {
    final feedback = _CountingFeedback();
    await pumpScene(tester, feedback: feedback);
    final rest = rectOf(tester, 'tall');

    await tester.tap(find.byKey(const Key('crew-tall')));
    await tester.pump();
    expect(feedback.taps, 1);
    expect(poseOf(tester, 'tall'), 'shock');
    expect(poseOf(tester, 'box'), 'calm');

    await tester.pump(const Duration(milliseconds: 175));
    expect(rectOf(tester, 'tall').top, lessThan(rest.top - 5));
    expect(rectOf(tester, 'tall').top, greaterThan(rest.top - 17));

    await tester.pump(const Duration(milliseconds: 300));
    expect(poseOf(tester, 'tall'), 'calm');
    expect(rectOf(tester, 'tall').top, closeTo(rest.top, 0.5));
  });

  testWidgets('a tap on the imposter ducks it behind its card', (tester) async {
    final feedback = _CountingFeedback();
    await pumpScene(tester, feedback: feedback);
    final rest = rectOf(tester, 'imposter');

    await tester.tap(find.byKey(const Key('crew-imposter')));
    await tester.pump();
    expect(feedback.taps, 1);
    expect(poseOf(tester, 'imposter'), 'hide');
    await tester.pump(const Duration(milliseconds: 300));
    expect(rectOf(tester, 'imposter').top, greaterThan(rest.top + 10));

    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pump(const Duration(milliseconds: 300));
    expect(poseOf(tester, 'imposter'), 'calm');
    expect(rectOf(tester, 'imposter').top, closeTo(rest.top, 0.5));
  });

  testWidgets('with reduced motion nothing moves and no act runs', (
    tester,
  ) async {
    await pumpScene(tester, disableAnimations: true);
    final tall = rectOf(tester, 'tall');
    final imposter = rectOf(tester, 'imposter');

    await tester.pump(const Duration(seconds: 30));
    expect(poseOf(tester, 'imposter'), 'calm');
    expect(tester.hasRunningAnimations, isFalse);

    await tester.tap(find.byKey(const Key('crew-tall')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(poseOf(tester, 'tall'), 'shock');
    expect(rectOf(tester, 'tall'), tall);
    await tester.pump(const Duration(milliseconds: 400));
    expect(poseOf(tester, 'tall'), 'calm');

    await tester.tap(find.byKey(const Key('crew-imposter')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(poseOf(tester, 'imposter'), 'panic');
    expect(rectOf(tester, 'imposter'), imposter);
    await tester.pump(const Duration(seconds: 2));
    expect(poseOf(tester, 'imposter'), 'calm');
  });

  testWidgets('the act stops while the app is paused and goes on after', (
    tester,
  ) async {
    await pumpScene(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    await tester.pump(const Duration(seconds: 40));
    expect(poseOf(tester, 'imposter'), 'calm');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await waitFor(tester, () => poseOf(tester, 'imposter') != 'calm');
  });

  testWidgets('a pause in the middle of an act brings the calm faces back', (
    tester,
  ) async {
    await pumpScene(tester);
    await waitFor(tester, () => poseOf(tester, 'imposter') == 'panic');
    // Not the paused state: frames stop there and the faces cannot change.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(poseOf(tester, 'imposter'), 'calm');
    expect(poseOf(tester, 'tall'), 'calm');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });

  testWidgets('the act stops when the ticker mode is off', (tester) async {
    await pumpScene(tester, tickers: false);
    await tester.pump(const Duration(seconds: 40));
    expect(poseOf(tester, 'imposter'), 'calm');
  });

  testWidgets('the act stops after 60 seconds without a pointer', (
    tester,
  ) async {
    await pumpScene(tester);
    await tester.pump(const Duration(seconds: 61));
    await waitForCalm(tester);

    for (var i = 0; i < 300; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(poseOf(tester, 'imposter'), 'calm');
    }

    // Any pointer wakes it up again.
    await tester.tapAt(const Offset(2, 2));
    await waitFor(tester, () => poseOf(tester, 'imposter') != 'calm');
  });

  testWidgets('leaves no timer or controller behind, and settles', (
    tester,
  ) async {
    await pumpScene(tester);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('crew-tall')));
    await tester.tap(find.byKey(const Key('crew-imposter')));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    expect(tester.hasRunningAnimations, isFalse);
    // The test binding fails the test when a Timer is still pending.
  });

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    for (final width in [320.0, 390.0, 600.0, 900.0]) {
      testWidgets('fits at $width px, text scale 1.3, ${locale.languageCode}', (
        tester,
      ) async {
        final semantics = tester.ensureSemantics();
        await pumpScene(
          tester,
          width: width,
          textScale: 1.3,
          locale: locale,
          topInset: 24,
          trailing: const SizedBox(key: Key('trailing'), width: 44, height: 44),
        );
        expect(tester.takeException(), isNull);

        // The scene takes all the height it is given.
        final size = tester.getSize(find.byType(CrewScene));
        expect(size, Size(width, 900));

        // The title stays on the scene and centred, in one piece.
        final title = tester.getRect(find.byType(Text).first);
        expect(title.left, greaterThanOrEqualTo(0));
        expect(title.right, lessThanOrEqualTo(width));
        expect(title.center.dx, closeTo(width / 2, 1));

        // Only the trailing slot follows the direction.
        final trailing = tester.getCenter(find.byKey(const Key('trailing')));
        expect(trailing.dx > width / 2, locale.languageCode == 'en');
        expect(tester.getTopLeft(find.byKey(const Key('trailing'))).dy, 32);

        // One label for the whole scene: the title.
        expect(find.bySemanticsLabel(RegExp('.+')), findsWidgets);
        semantics.dispose();
      });
    }
  }

  group('the lamp', () {
    const length = 1800;
    double at(int ms) => ms / length;

    test('light has its key values and is full at both ends', () {
      expect(lampLight(0), 1);
      expect(lampLight(1), 1);
      for (final (ms, light) in [
        (150, .70),
        (300, 1.0),
        (475, .45),
        (650, .85),
        (850, 0.0),
        (1000, 0.0),
        (1200, 0.0),
        (1320, .25),
        (1450, 0.0),
      ]) {
        expect(lampLight(at(ms)), closeTo(light, 1e-9), reason: '$ms ms');
      }
    });

    test('shade dims once and is clear at both ends', () {
      expect(lampShade(0), 0);
      expect(lampShade(1), 0);
      expect(lampShade(at(650)), 0);
      expect(lampShade(at(750)), inExclusiveRange(0, 1));
      for (final ms in [850, 1000, 1320, 1450]) {
        expect(lampShade(at(ms)), 1, reason: '$ms ms');
      }
      expect(lampShade(at(1600)), inExclusiveRange(0, 1));
    });

    test('swing stays within 2 degrees and is 0 at both ends', () {
      expect(lampSwing(0), 0);
      expect(lampSwing(1), 0);
      for (var ms = 0; ms <= length; ms++) {
        expect(lampSwing(at(ms)).abs(), lessThanOrEqualTo(2));
      }
    });

    test('has at most 3 dark dips within any second', () {
      final dips = <int>[];
      var falling = false;
      var fallEnd = 0;
      var last = lampLight(0);
      for (var ms = 1; ms <= length; ms++) {
        final now = lampLight(at(ms));
        if (now < last - 1e-12) {
          falling = true;
          fallEnd = ms;
        } else if (now > last + 1e-12 && falling) {
          dips.add(fallEnd);
          falling = false;
        }
        last = now;
      }
      expect(dips, isNotEmpty);
      for (final start in dips) {
        final inWindow = dips.where((d) => d >= start && d <= start + 1000);
        expect(inWindow.length, lessThanOrEqualTo(3), reason: 'from $start');
      }
    });

    test('painters repaint only for a real change', () {
      final lamp = CrewLamp(const TestVSync());
      addTearDown(lamp.dispose);
      final other = CrewLamp(const TestVSync());
      addTearDown(other.dispose);
      CrewFrame frame(double width) => CrewFrame.fit(Size(width, 600), 0);
      CrewLampPainter painter(CrewLamp l, double width) =>
          CrewLampPainter(lamp: l, frame: frame(width));
      expect(painter(lamp, 360).shouldRepaint(painter(lamp, 360)), isFalse);
      expect(painter(lamp, 360).shouldRepaint(painter(lamp, 300)), isTrue);
      expect(painter(lamp, 360).shouldRepaint(painter(other, 360)), isTrue);
      expect(
        CrewShadePainter(
          lamp: lamp,
        ).shouldRepaint(CrewShadePainter(lamp: lamp)),
        isFalse,
      );
      expect(
        CrewShadePainter(
          lamp: lamp,
        ).shouldRepaint(CrewShadePainter(lamp: other)),
        isTrue,
      );
    });

    test('the cord hangs from under the Dynamic Island on iPhones', () {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      double hang(double inset) =>
          CrewFrame.fit(const Size(390, 600), inset).hangTop;
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(
        [
          for (final i in [59.0, 62.0, 68.0]) hang(i),
        ],
        [43, 46, 52],
      );
      expect(
        [
          for (final i in [50.0, 32.0, 0.0]) hang(i),
        ],
        [0, 0, 0],
      );
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(hang(62), 0);
      debugDefaultTargetPlatformOverride = null;
    });

    testWidgets('nothing of the lamp is drawn above the island on iOS', (
      tester,
    ) async {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final lamp = CrewLamp(tester);
      addTearDown(lamp.dispose);

      // The first row of the lamp's picture that has any ink.
      Future<int> firstInkRow(TargetPlatform platform) async {
        debugDefaultTargetPlatformOverride = platform;
        final recorder = ui.PictureRecorder();
        // The frame reads the platform while it paints, so keep it set.
        CrewLampPainter(
          lamp: lamp,
          frame: CrewFrame.fit(const Size(390, 600), 62),
        ).paint(Canvas(recorder), const Size(390, 600));
        debugDefaultTargetPlatformOverride = null;
        final bytes = await tester.runAsync(() async {
          final image = await recorder.endRecording().toImage(390, 600);
          return (await image.toByteData())!;
        });
        for (var y = 0; y < 600; y++) {
          for (var x = 0; x < 390; x++) {
            if (bytes!.getUint8((y * 390 + x) * 4 + 3) > 0) return y;
          }
        }
        return -1;
      }

      expect(await firstInkRow(TargetPlatform.iOS), inInclusiveRange(40, 46));
      expect(await firstInkRow(TargetPlatform.android), inInclusiveRange(0, 4));
    });

    testWidgets('the faces turn to the stare only while dark', (tester) async {
      await pumpScene(tester);
      var flickered = false;
      await waitFor(tester, () {
        final value = lampValue(tester);
        if (value > 0) flickered = true;
        // Until the dark hold (1000 ms, a little over half) the faces stay calm.
        if (value < .5) expect(poseOf(tester, 'tall'), 'calm');
        return poseOf(tester, 'imposter') != 'calm';
      });
      expect(flickered, isTrue);
      expect(poseOf(tester, 'imposter'), 'panic');
      expect(lampLight(lampValue(tester)), 0);

      // The stare lasts 900 ms from the moment the light is back.
      var spent = 0;
      await waitFor(tester, () => lampValue(tester) == 1);
      while (poseOf(tester, 'imposter') != 'calm') {
        await tester.pump(const Duration(milliseconds: 50));
        spent += 50;
      }
      expect(spent, inInclusiveRange(800, 1000));
    });

    testWidgets('a tap during the dark still works', (tester) async {
      await pumpScene(tester);
      await waitForDark(tester);
      await tester.tap(find.byKey(const Key('crew-tall')));
      await tester.pump();
      expect(poseOf(tester, 'tall'), 'shock');
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('the ticker mode going off in the dark brings the light', (
      tester,
    ) async {
      await pumpScene(tester);
      await waitForDark(tester);
      await pumpScene(tester, tickers: false);
      expect(lampLight(lampValue(tester)), 1);
      expect(lampShade(lampValue(tester)), 0);
      expect(poseOf(tester, 'imposter'), 'calm');
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the app going inactive in the dark brings the light', (
      tester,
    ) async {
      await pumpScene(tester);
      await waitForDark(tester);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(lampLight(lampValue(tester)), 1);
      expect(lampShade(lampValue(tester)), 0);
      expect(poseOf(tester, 'imposter'), 'calm');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    });

    testWidgets('with reduced motion it never dims', (tester) async {
      await pumpScene(tester, disableAnimations: true);
      for (var i = 0; i < 300; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        expect(lampLight(lampValue(tester)), 1);
        expect(lampShade(lampValue(tester)), 0);
      }
    });

    testWidgets(
      'the shade is under the title, the lamp and the trailing, over the rest',
      (tester) async {
        await pumpScene(
          tester,
          trailing: const SizedBox(key: Key('trailing'), width: 44, height: 44),
        );
        final order = tester.allRenderObjects.toList();
        final shade = order.indexWhere(
          (r) => r is RenderCustomPaint && r.painter is CrewShadePainter,
        );
        final table = order.indexWhere(
          (r) => r is RenderCustomPaint && r.painter is CrewTablePainter,
        );
        final lamp = order.indexWhere(
          (r) => r is RenderCustomPaint && r.painter is CrewLampPainter,
        );
        final title = order.indexWhere(
          (r) => r is RenderParagraph && r.text.toPlainText() == _enTitle,
        );
        final trailing = order.indexOf(
          tester.renderObject(find.byKey(const Key('trailing'))),
        );
        expect(shade, isNonNegative);
        // The bodies and cards are the pictures drawn before the shade; the
        // eyes drawn again after it are the only ones over it.
        expect(order.indexWhere((r) => r is RenderImage), lessThan(shade));
        expect(table, lessThan(shade));
        expect(lamp, greaterThan(shade));
        expect(title, greaterThan(shade));
        expect(trailing, greaterThan(shade));
      },
    );
  });

  testWidgets('the scene has one semantic label, the title', (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScene(tester);
    expect(find.bySemanticsLabel(_enTitle), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'calm|shock|look')), findsNothing);
    semantics.dispose();
  });

  testWidgets('the drawing is not mirrored in Arabic', (tester) async {
    await pumpScene(tester);
    final english = rectOf(tester, 'tall');
    await pumpScene(tester, locale: const Locale('ar'));
    expect(rectOf(tester, 'tall'), english);
  });
}
