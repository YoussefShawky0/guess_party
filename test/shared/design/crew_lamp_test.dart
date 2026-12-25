import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/shared/design/crew_scene.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/crew_scene_bodies.dart';
import 'package:guess_party/shared/design/crew_scene_eyes.dart';
import 'package:guess_party/shared/design/crew_scene_lamp.dart';
import 'package:guess_party/shared/design/crew_scene_lamp_painters.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/home_view_harness.dart';

const _turnOff = 'Turn the lamp off';
const _turnOn = 'Turn the lamp on';

Future<void> _pumpScene(
  WidgetTester tester, {
  Size size = const Size(390, 900),
  bool reduceMotion = false,
  bool tickers = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    gameTestApp(
      disableAnimations: reduceMotion,
      home: Scaffold(
        body: TickerMode(enabled: tickers, child: const CrewScene()),
      ),
    ),
  );
  await tester.pump();
}

CrewLamp _lamp(WidgetTester tester) => tester
    .widgetList<CustomPaint>(find.byType(CustomPaint))
    .map((paint) => paint.painter)
    .whereType<CrewLampPainter>()
    .single
    .lamp;

String _pose(WidgetTester tester, String key) {
  final image = tester.widget<Image>(
    find.descendant(
      of: find.byKey(Key('crew-$key')),
      matching: find.byType(Image),
    ),
  );
  return (image.image as AssetImage).assetName
      .split('/')
      .last
      .replaceAll('.png', '')
      .split('_')
      .last;
}

/// A tap, then the frame that starts the lamp's clock.
Future<void> _tapLamp(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('crew-lamp')));
  await tester.pump();
}

/// Where each eye is on the screen, left to right: (centre, radius).
List<(Offset, double)> _eyes(WidgetTester tester) {
  final points = <(Offset, double)>[];
  final clips = find.byWidgetPredicate(
    (w) => w is ClipPath && w.clipper is CrewEyeClipper,
  );
  for (final element in clips.evaluate()) {
    final render = element.renderObject! as RenderBox;
    final matrix = render.getTransformTo(null);
    final clipper = (element.widget as ClipPath).clipper! as CrewEyeClipper;
    for (final eye in clipper.eyes) {
      final local = Offset(crewFeetX + eye.x, crewFeetY + eye.y);
      final centre = MatrixUtils.transformPoint(matrix, local);
      // The matrix scales x and y alike, but not z: measure on the screen.
      final edge = MatrixUtils.transformPoint(
        matrix,
        local + Offset(eye.radius, 0),
      );
      points.add((centre, (edge - centre).distance));
    }
  }
  return points..sort((a, b) => a.$1.dx.compareTo(b.$1.dx));
}

double _eyeOpacity(WidgetTester tester) => tester
    .widget<FadeTransition>(
      find.byWidgetPredicate(
        (w) => w is FadeTransition && w.child is CrewBodies,
      ),
    )
    .opacity
    .value;

void main() {
  setUpAll(loadGameFonts);

  group('the switch', () {
    testWidgets('is a 64 px button that says what a tap does', (tester) async {
      final semantics = tester.ensureSemantics();
      for (final width in [320.0, 390.0, 900.0]) {
        await _pumpScene(tester, size: Size(width, 900));
        final size = tester.getSize(find.byKey(const Key('crew-lamp')));
        expect(size.width, greaterThanOrEqualTo(64));
        expect(size.height, greaterThanOrEqualTo(64));
      }
      final off = tester.getSemantics(find.bySemanticsLabel(_turnOff));
      expect(off.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(off.getSemanticsData().flagsCollection.isButton, isTrue);
      expect(find.bySemanticsLabel(_turnOn), findsNothing);

      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.bySemanticsLabel(_turnOn), findsOneWidget);
      expect(find.bySemanticsLabel(_turnOff), findsNothing);
      semantics.dispose();
    });

    testWidgets('a tap puts the light out and the room stays dark', (
      tester,
    ) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      expect(lamp.isOn, isTrue);
      expect(_eyeOpacity(tester), 0);

      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));
      expect(lamp.isOn, isFalse);
      expect(lamp.light, 0);
      expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
      expect(_eyeOpacity(tester), 1);

      // Nothing acts and nothing changes, however long it is left.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(seconds: 5));
        expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
        expect(lamp.act.value, 0);
        expect(_pose(tester, 'imposter'), 'calm');
        expect(_pose(tester, 'tall'), 'calm');
      }
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the eyes sit on the eyes of the drawing', (tester) async {
      // The size at which the scene is the approved picture: 1.06 times the
      // width, its top at 87.9.
      await _pumpScene(tester, size: const Size(360, 482.2));
      // From 23-home.html: centre x, centre y, radius, half the gap. The drawing
      // rounds them and ignores the tilt of each pair, so 2.5 px is the match.
      const drawn = [
        (34.0, 184.0, 12.0, 13.3),
        (113.0, 223.0, 15.5, 19.0),
        (194.0, 181.0, 16.0, 26.0),
        (267.0, 173.0, 11.0, 11.8),
        (332.0, 218.0, 11.0, 12.2),
      ];
      final expected = [
        for (final (x, y, r, d) in drawn)
          for (final side in [-d, d])
            (Offset((x + side) * 1.06 - 10.8, y * 1.06 + 87.9), r * 1.06),
      ]..sort((a, b) => a.$1.dx.compareTo(b.$1.dx));
      final eyes = _eyes(tester);
      expect(eyes, hasLength(10));
      for (var i = 0; i < 10; i++) {
        expect(eyes[i].$1.dx, closeTo(expected[i].$1.dx, 2.5), reason: '$i');
        expect(eyes[i].$1.dy, closeTo(expected[i].$1.dy, 2.5), reason: '$i');
        expect(eyes[i].$2, closeTo(expected[i].$2, .4), reason: '$i');
      }
    });

    testWidgets('a tap on a character in the dark moves its eyes with it', (
      tester,
    ) async {
      await _pumpScene(tester);
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));
      final rest = _eyes(tester).first.$1;
      await tester.tap(find.byKey(const Key('crew-tall')));
      await tester.pump();
      expect(_pose(tester, 'tall'), 'shock');
      await tester.pump(const Duration(milliseconds: 175));
      expect(_eyes(tester).first.$1.dy, lessThan(rest.dy - 5));
      await tester.pump(const Duration(milliseconds: 400));
      expect(_eyes(tester).first.$1, rest);
      expect(_lamp(tester).isOn, isFalse);
    });

    testWidgets('the next tap puts it on with a short flicker', (tester) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));

      await _tapLamp(tester);
      expect(lamp.isOn, isTrue);
      final light = <double>[];
      final shade = <double>[];
      for (var ms = 0; ms < 700; ms += 20) {
        await tester.pump(const Duration(milliseconds: 20));
        light.add(lamp.light);
        shade.add(lamp.shade);
      }
      // Back to full light within 600 ms, with the light trembling on the way
      // but the room only ever getting brighter.
      expect(light.last, 1);
      expect(shade.last, 0);
      expect(light.indexWhere((v) => v == 1) * 20, lessThanOrEqualTo(660));
      var dips = 0;
      for (var i = 1; i < light.length; i++) {
        if (light[i] < light[i - 1] - 1e-9) dips++;
        expect(shade[i], lessThanOrEqualTo(shade[i - 1] + 1e-9));
      }
      expect(dips, greaterThan(0));
      expect(tester.hasRunningAnimations, isFalse);
    });

    test('the flicker darkens at most three times in a second', () {
      var falling = false;
      var dips = 0;
      var last = lampFlicker(0);
      for (var ms = 1; ms <= lampOnLength.inMilliseconds; ms++) {
        final now = lampFlicker(ms / lampOnLength.inMilliseconds);
        if (now < last - 1e-12) {
          if (!falling) dips++;
          falling = true;
        } else if (now > last + 1e-12) {
          falling = false;
        }
        last = now;
      }
      expect(dips, inInclusiveRange(1, 3));
      expect(lampFlicker(0), 0);
      expect(lampFlicker(1), 1);
    });

    testWidgets('acts come back after the light does', (tester) async {
      await _pumpScene(tester);
      await _tapLamp(tester);
      await tester.pump(const Duration(seconds: 30));
      await _tapLamp(tester);
      var spent = 0;
      while (_pose(tester, 'imposter') == 'calm' && spent < 14000) {
        await tester.pump(const Duration(milliseconds: 50));
        spent += 50;
      }
      expect(spent, lessThan(14000));
    });
  });

  group('races', () {
    Future<void> waitForAct(
      WidgetTester tester,
      bool Function(CrewLamp) at,
    ) async {
      final lamp = _lamp(tester);
      var spent = 0;
      while (!at(lamp)) {
        expect(spent, lessThan(12000), reason: 'the act never came');
        await tester.pump(const Duration(milliseconds: 20));
        spent += 20;
      }
    }

    testWidgets('a tap during the automatic flicker wins at once', (
      tester,
    ) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      await waitForAct(tester, (l) => l.act.value > .1 && l.act.value < .3);
      await _tapLamp(tester);
      expect(lamp.act.value, 0);
      expect(lamp.isOn, isFalse);
      expect(_pose(tester, 'imposter'), 'calm');
      await tester.pump(const Duration(milliseconds: 400));
      expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
      await tester.pump(const Duration(seconds: 60));
      expect(lamp.act.value, 0);
      expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
    });

    testWidgets('a tap in the dark of the act carries on dark, not light', (
      tester,
    ) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      await waitForAct(tester, (l) => lampShade(l.act.value) == 1);
      final before = lamp.shade;
      await _tapLamp(tester);
      expect(lamp.shade, greaterThanOrEqualTo(before - 1e-9));
      await tester.pump(const Duration(milliseconds: 400));
      expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
      expect(lamp.light, 0);
      expect(_pose(tester, 'imposter'), 'calm');
    });

    testWidgets('a tap in the stare puts the faces back to calm', (
      tester,
    ) async {
      await _pumpScene(tester);
      var spent = 0;
      while (_pose(tester, 'imposter') != 'panic') {
        expect(spent, lessThan(12000));
        await tester.pump(const Duration(milliseconds: 50));
        spent += 50;
      }
      await _tapLamp(tester);
      expect(_pose(tester, 'imposter'), 'calm');
      expect(_pose(tester, 'pear'), 'calm');
      await tester.pump(const Duration(seconds: 3));
      expect(_pose(tester, 'imposter'), 'calm');
    });

    testWidgets('quick taps end in the state of the last one', (tester) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      for (final taps in [2, 3, 4, 5, 6, 7]) {
        // Some in the same frame, some a few frames apart.
        for (var i = 0; i < taps; i++) {
          await tester.tap(find.byKey(const Key('crew-lamp')));
          if (i.isOdd) await tester.pump(const Duration(milliseconds: 30));
        }
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        final on = taps.isEven;
        expect(lamp.isOn, on, reason: '$taps taps');
        expect(lamp.shade, on ? 0 : closeTo(lampNightOpacity, 1e-9));
        expect(lamp.light, on ? 1 : 0);
        expect(_eyeOpacity(tester), on ? 0 : 1);
        expect(tester.hasRunningAnimations, isFalse);
        // Put it back to lit for the next round.
        if (!on) await _tapLamp(tester);
        await tester.pump(const Duration(seconds: 1));
      }
    });

    testWidgets('a tap in the middle of the flicker goes the other way', (
      tester,
    ) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 200));
      expect(lamp.shade, inExclusiveRange(0, lampNightOpacity));
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 400));
      expect(lamp.isOn, isFalse);
      expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
    });
  });

  group('leaving', () {
    testWidgets('the app going to the background settles mid-flicker lit', (
      tester,
    ) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 150));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(lamp.light, 1);
      expect(lamp.shade, 0);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(const Duration(minutes: 5));
      expect(lamp.act.value, 0);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
    });

    testWidgets('a duck cut short by leaving does not stay sunk', (
      tester,
    ) async {
      await _pumpScene(tester);
      final imposter = find.byKey(const Key('crew-imposter'));
      final rest = tester.getTopLeft(imposter).dy;
      await tester.tap(imposter);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.getTopLeft(imposter).dy, greaterThan(rest + 5));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(_pose(tester, 'imposter'), 'calm');
      expect(tester.getTopLeft(imposter).dy, closeTo(rest, .5));
    });

    testWidgets('the dark survives the app going away and coming back', (
      tester,
    ) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(minutes: 2));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(lamp.isOn, isFalse);
      expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('the tab going away mid-flicker leaves nothing running', (
      tester,
    ) async {
      await _pumpScene(tester);
      final lamp = _lamp(tester);
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 300));
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await _pumpScene(tester, tickers: false);
      expect(lamp.shade, 0);
      expect(lamp.light, 1);
      expect(tester.hasRunningAnimations, isFalse);
      await tester.pump(const Duration(minutes: 5));
      expect(lamp.act.value, 0);
    });

    testWidgets('dispose in the middle of anything leaves no timer', (
      tester,
    ) async {
      await _pumpScene(tester);
      await tester.tap(find.byKey(const Key('crew-tall')));
      await tester.tap(find.byKey(const Key('crew-imposter')));
      await _tapLamp(tester);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(const SizedBox());
      expect(tester.hasRunningAnimations, isFalse);
      // The test binding fails the test when a Timer is still pending.
    });

    testWidgets('dispose while lit and acting leaves no timer', (tester) async {
      await _pumpScene(tester);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('reduced motion', () {
    testWidgets('switches at once, with no flicker and nothing running', (
      tester,
    ) async {
      await _pumpScene(tester, reduceMotion: true);
      final lamp = _lamp(tester);

      await tester.tap(find.byKey(const Key('crew-lamp')));
      await tester.pump();
      expect(lamp.shade, closeTo(lampNightOpacity, 1e-9));
      expect(lamp.light, 0);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.tap(find.byKey(const Key('crew-lamp')));
      await tester.pump();
      expect(lamp.shade, 0);
      expect(lamp.light, 1);
      expect(tester.hasRunningAnimations, isFalse);

      await tester.tap(find.byKey(const Key('crew-lamp')));
      await tester.pump(const Duration(seconds: 30));
      expect(lamp.isOn, isFalse);
      expect(lamp.act.value, 0);
    });
  });

  group('in Home', () {
    testWidgets('the title and the buttons keep working in the dark', (
      tester,
    ) async {
      final router = await pumpHome(tester);
      await tester.tap(find.byKey(const Key('crew-lamp')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('Open a room').hitTestable(), findsOneWidget);
      expect(find.text("Who's the Imposter?"), findsOneWidget);

      await tester.tap(find.text('Open a room'));
      await settleHome(tester);
      expect(find.text(AppRoutes.createRoom), findsOneWidget);
      router.pop();
      await settleHome(tester);

      // Still dark on coming back, and the next tap lights it.
      expect(_lamp(tester).isOn, isFalse);
      await tester.tap(find.byKey(const Key('crew-lamp')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  });
}
