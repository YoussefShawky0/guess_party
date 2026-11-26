import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/flip_card.dart';

Widget _card({
  required bool flipped,
  VoidCallback? onTap,
  bool reduceMotion = false,
}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reduceMotion),
    child: Scaffold(
      body: Center(
        child: FlipCard(
          isFlipped: flipped,
          onTap: onTap,
          front: const SizedBox(width: 200, height: 200, child: Text('front')),
          back: const SizedBox(width: 200, height: 200, child: Text('secret')),
        ),
      ),
    ),
  ),
);

void main() {
  testWidgets('turns over to the back, showing one face at a time', (
    tester,
  ) async {
    await tester.pumpWidget(_card(flipped: false));
    expect(find.text('front'), findsOneWidget);
    expect(find.text('secret'), findsNothing);

    await tester.pumpWidget(_card(flipped: true));
    await tester.pump(const Duration(milliseconds: 150));
    // Still in the first half of the turn: the secret is not drawn yet.
    expect(find.text('front'), findsOneWidget);
    expect(find.text('secret'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('secret'), findsOneWidget);
    expect(find.text('front'), findsNothing);
  });

  testWidgets('going back to the front is instant (no flash of the secret)', (
    tester,
  ) async {
    await tester.pumpWidget(_card(flipped: true));
    expect(find.text('secret'), findsOneWidget);

    await tester.pumpWidget(_card(flipped: false));
    expect(find.text('front'), findsOneWidget);
    expect(find.text('secret'), findsNothing);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('reduce motion switches faces without the turn', (tester) async {
    await tester.pumpWidget(_card(flipped: false, reduceMotion: true));
    await tester.pumpWidget(_card(flipped: true, reduceMotion: true));
    expect(find.text('secret'), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('tapping works only while face down', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_card(flipped: false, onTap: () => taps++));
    await tester.tap(find.byType(FlipCard));
    expect(taps, 1);

    await tester.pumpWidget(_card(flipped: true, onTap: () => taps++));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FlipCard));
    expect(taps, 1);
  });
}
