import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/shared/design/crew_scene.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';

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

  testWidgets('is calm at first and stays so for 7 seconds', (tester) async {
    await pumpScene(tester);
    expect(poseOf(tester, 'imposter'), 'calm');
    expect(poseOf(tester, 'tall'), 'calm');
    expect(poseOf(tester, 'pear'), 'calm');
    await tester.pump(const Duration(milliseconds: 6900));
    expect(poseOf(tester, 'imposter'), 'calm');
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('plays glance, stare and duck, one after the other', (
    tester,
  ) async {
    await pumpScene(tester);
    final calmRect = rectOf(tester, 'imposter');

    // 1. The crew glance at the imposter, who starts to sweat.
    await waitFor(tester, () => poseOf(tester, 'imposter') == 'watched');
    expect(poseOf(tester, 'tall'), 'look');
    expect(poseOf(tester, 'box'), 'look');
    expect(poseOf(tester, 'pear'), 'look');
    await waitForCalm(tester);
    expect(poseOf(tester, 'pear'), 'calm');

    // 2. All stare, the imposter panics, the round and the pear are shocked.
    await waitFor(tester, () => poseOf(tester, 'imposter') == 'panic');
    expect(poseOf(tester, 'pear'), 'shock');
    expect(poseOf(tester, 'round'), 'shock');
    expect(poseOf(tester, 'tall'), 'look');
    await waitForCalm(tester);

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
    expect(rectOf(tester, 'tall').top, greaterThan(rest.top - 16));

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
    await waitFor(tester, () => poseOf(tester, 'imposter') == 'watched');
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

        final scale = (width < 600 ? width : 600) / 360;
        final size = tester.getSize(find.byType(CrewScene));
        expect(size.width, width);
        expect(size.height, closeTo(24 + 372 * scale, 0.01));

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
