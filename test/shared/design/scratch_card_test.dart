import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/scratch_card.dart';

final _cover = find.byKey(const Key('scratch-cover'));

Widget _card({VoidCallback? onRevealed}) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: ScratchCard(
        coverLabel: 'Scratch',
        onRevealed: onRevealed,
        child: const SizedBox(width: 200, height: 200, child: Text('secret')),
      ),
    ),
  ),
);

double _coverOpacity(WidgetTester tester) =>
    tester.widget<AnimatedOpacity>(_cover).opacity;

/// Rubs back and forth over the card in rows [rows] apart.
Future<void> _scratchRows(WidgetTester tester, int rows) async {
  final box = tester.getRect(find.byType(ScratchCard));
  for (var i = 0; i < rows; i++) {
    final y = box.top + 20 + i * 40;
    final gesture = await tester.startGesture(Offset(box.left + 5, y));
    for (var x = box.left + 5; x <= box.right - 5; x += 10) {
      await gesture.moveTo(Offset(x, y));
    }
    await gesture.up();
  }
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a small scratch keeps the cover on', (tester) async {
    var revealed = 0;
    await tester.pumpWidget(_card(onRevealed: () => revealed++));
    expect(_coverOpacity(tester), 1);

    await _scratchRows(tester, 1);
    expect(revealed, 0);
    expect(_coverOpacity(tester), 1);
  });

  testWidgets('scratching about half clears the cover once', (tester) async {
    var revealed = 0;
    await tester.pumpWidget(_card(onRevealed: () => revealed++));

    await _scratchRows(tester, 5);
    expect(revealed, 1);
    expect(_coverOpacity(tester), 0);

    // More scratching does not call it again.
    await _scratchRows(tester, 5);
    expect(revealed, 1);
  });

  testWidgets('screen readers can reveal with a tap', (tester) async {
    final handle = tester.ensureSemantics();
    var revealed = 0;
    await tester.pumpWidget(_card(onRevealed: () => revealed++));
    expect(find.bySemanticsLabel('secret'), findsNothing);

    tester.semantics.tap(find.semantics.byLabel('Scratch'));
    await tester.pumpAndSettle();
    expect(revealed, 1);
    expect(find.bySemanticsLabel('secret'), findsOneWidget);
    handle.dispose();
  });
}
