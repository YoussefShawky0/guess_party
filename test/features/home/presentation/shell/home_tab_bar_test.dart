import 'dart:ui' show Tristate;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/shared/design/press_area.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/home_view_harness.dart';

Finder _key(String key) => find.byKey(Key(key));

Finder _inBar(Finder matching) =>
    find.descendant(of: _key('home-tab-bar'), matching: matching);

double _pillX(WidgetTester tester) =>
    tester.getCenter(_key('home-tab-pill-shape')).dx;

double _iconScale(WidgetTester tester, String tab) => tester
    .widget<AnimatedScale>(
      find.descendant(of: _key(tab), matching: find.byType(AnimatedScale)),
    )
    .scale;

void main() {
  setUpAll(loadGameFonts);

  testWidgets('no ink, splash, highlight or hover box on the bar', (
    tester,
  ) async {
    await pumpHome(tester);
    for (final type in [InkWell, InkResponse, IconButton, ListTile, Ink]) {
      expect(_inBar(find.byType(type)), findsNothing, reason: type.toString());
    }
    // A hold and a mouse hover leave nothing behind: the only things that
    // change are the icon's scale and, for a keyboard, the ring.
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: tester.getCenter(_key('home-tab-arena')));
    await tester.pump();
    final hold = await tester.startGesture(
      tester.getCenter(_key('home-tab-arena')),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(_inBar(find.byType(InkWell)), findsNothing);
    await hold.up();
    await tester.pump();
  });

  testWidgets('Home has no ink on its strip, buttons or corners', (
    tester,
  ) async {
    await pumpHome(tester);
    final home = find.byType(HomeView);
    for (final type in [InkWell, InkResponse, IconButton, TextButton]) {
      expect(
        find.descendant(of: home, matching: find.byType(type)),
        findsNothing,
        reason: type.toString(),
      );
    }
  });

  testWidgets('the icon presses in while held and comes back', (tester) async {
    await pumpHome(tester);
    expect(_iconScale(tester, 'home-tab-arena'), 1);
    final hold = await tester.startGesture(
      tester.getCenter(_key('home-tab-arena')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_iconScale(tester, 'home-tab-arena'), lessThan(1));
    expect(_iconScale(tester, 'home-tab-play'), 1);
    await hold.up();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_iconScale(tester, 'home-tab-arena'), 1);
  });

  testWidgets('with reduced motion the icon does not move', (tester) async {
    await pumpHome(tester, reduceMotion: true);
    final hold = await tester.startGesture(
      tester.getCenter(_key('home-tab-arena')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 150));
    expect(_iconScale(tester, 'home-tab-arena'), 1);
    await hold.up();
    await tester.pump();
  });

  testWidgets('the selected pill slides to the new tab in about 180 ms', (
    tester,
  ) async {
    await pumpHome(tester);
    final from = _pillX(tester);
    expect(from, closeTo(tester.getCenter(_key('home-tab-play')).dx, .5));
    final to = tester.getCenter(_key('home-tab-arena')).dx;

    await tester.tap(_key('home-tab-arena'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 60));
    expect(_pillX(tester), inExclusiveRange(from, to));
    await tester.pump(const Duration(milliseconds: 90));
    expect(_pillX(tester), inExclusiveRange(from, to));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_pillX(tester), closeTo(to, .5));
    expect(find.text('tab:${AppRoutes.arena}'), findsOneWidget);
  });

  testWidgets('with reduced motion the pill is there at once', (tester) async {
    await pumpHome(tester, reduceMotion: true);
    final to = tester.getCenter(_key('home-tab-arena')).dx;
    await tester.tap(_key('home-tab-arena'));
    await tester.pump();
    await tester.pump();
    expect(_pillX(tester), closeTo(to, .5));
  });

  testWidgets('the pill follows the direction of the text', (tester) async {
    for (final locale in const [Locale('ar'), Locale('en')]) {
      await pumpHome(tester, locale: locale);
      for (final tab in ['home-tab-play', 'home-tab-arena']) {
        await tester.tap(_key(tab));
        await settleHome(tester);
        expect(_pillX(tester), closeTo(tester.getCenter(_key(tab)).dx, .5));
      }
    }
  });

  testWidgets('keeps its semantics: label, button, selected, 48 px targets', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);
    final play = tester.getSemantics(_key('home-tab-play'));
    final data = play.getSemanticsData();
    expect(data.label, contains('Play'));
    expect(data.flagsCollection.isSelected, Tristate.isTrue);
    expect(data.flagsCollection.isButton, isTrue);
    final arena = tester
        .getSemantics(_key('home-tab-arena'))
        .getSemanticsData();
    expect(arena.flagsCollection.isSelected, isNot(Tristate.isTrue));
    for (final tab in [
      'home-tab-play',
      'home-tab-arena',
      'home-friends-button',
      'home-profile-chip',
    ]) {
      final size = tester.getSize(_key(tab));
      expect(size.height, greaterThanOrEqualTo(48), reason: tab);
      expect(size.width, greaterThanOrEqualTo(48), reason: tab);
    }
    semantics.dispose();
  });

  testWidgets('a keyboard sees which tab has the focus and can use it', (
    tester,
  ) async {
    await pumpHome(tester);
    bool ring(String tab) => tester
        .widgetList<DecoratedBox>(
          find.descendant(of: _key(tab), matching: find.byType(DecoratedBox)),
        )
        .any((box) => (box.decoration as BoxDecoration).border != null);

    expect(ring('home-tab-arena'), isFalse);
    var tabs = 0;
    while (!ring('home-tab-arena') && tabs < 40) {
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      tabs++;
    }
    expect(ring('home-tab-arena'), isTrue);
    expect(ring('home-tab-play'), isFalse);

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleHome(tester);
    expect(find.text('tab:${AppRoutes.arena}'), findsOneWidget);
  });

  testWidgets('PressArea does nothing without a tap handler', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PressArea(
            onTap: null,
            focusColor: Colors.white,
            builder: (_, pressed) => Text('$pressed'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('false'));
    await tester.pump();
    expect(find.text('false'), findsOneWidget);
  });
}
