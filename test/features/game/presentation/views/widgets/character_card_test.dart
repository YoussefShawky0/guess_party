import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/game/presentation/views/widgets/character_card.dart';

import '../../../../../helpers/game_ui_helpers.dart';
import '../../../../../helpers/online_round_helpers.dart';

const _boundary = Key('card-boundary');

Widget _card({
  required bool isImposter,
  String word = 'Cat',
  bool hidden = false,
  bool compact = false,
  VoidCallback? onToggle,
}) => onlineRoundApp(
  child: Center(
    child: RepaintBoundary(
      key: _boundary,
      child: SizedBox(
        width: 200,
        child: CharacterCard(
          isImposter: isImposter,
          word: word,
          hidden: hidden,
          compact: compact,
          onToggle: onToggle ?? () {},
        ),
      ),
    ),
  ),
);

Future<List<int>> _pixels(WidgetTester tester) async {
  final boundary =
      tester.renderObject(find.byKey(_boundary)) as RenderRepaintBoundary;
  late Uint8List bytes;
  await tester.runAsync(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    bytes = data!.buffer.asUint8List();
  });
  return bytes;
}

String _label(WidgetTester tester) =>
    tester.getSemantics(find.byType(CharacterCard)).label;

void main() {
  setUpAll(loadGameFonts);

  testWidgets('hidden card is pixel- and semantics-identical for both roles', (
    tester,
  ) async {
    // Rule 6: the card must not tell the table who the imposter is.
    await tester.pumpWidget(_card(isImposter: false, hidden: true));
    final innocentSize = tester.getSize(find.byType(CharacterCard));
    final innocentLabel = _label(tester);
    final innocentPixels = await _pixels(tester);

    await tester.pumpWidget(_card(isImposter: true, hidden: true));
    expect(tester.getSize(find.byType(CharacterCard)), innocentSize);
    expect(_label(tester), innocentLabel);
    expect(await _pixels(tester), innocentPixels);

    expect(innocentLabel, contains('Hidden'));
    expect(innocentLabel, contains('Tap to see your role'));
    final material = tester.widget<Material>(
      find.descendant(
        of: find.byType(CharacterCard),
        matching: find.byType(Material),
      ),
    );
    expect(material.color, AppColors.stageHidden);
  });

  testWidgets('a hidden card keeps the word and the role out of the tree', (
    tester,
  ) async {
    await tester.pumpWidget(_card(isImposter: false, hidden: true));
    expect(find.text('Cat', skipOffstage: false), findsNothing);
    expect(find.textContaining('Cat'), findsNothing);
    expect(_label(tester), isNot(contains('Cat')));

    await tester.pumpWidget(_card(isImposter: true, hidden: true));
    expect(
      find.text('You are the Imposter', skipOffstage: false),
      findsNothing,
    );
    expect(_label(tester), isNot(contains('Imposter')));
  });

  testWidgets('shown card says the word, or the imposter role, in its colour', (
    tester,
  ) async {
    await tester.pumpWidget(_card(isImposter: false));
    expect(find.text('Cat'), findsOneWidget);
    expect(find.text('Your word (tap to hide)'), findsOneWidget);

    await tester.pumpWidget(_card(isImposter: true, word: 'Cat'));
    expect(find.text('You are the Imposter'), findsOneWidget);
    expect(find.text('Cat'), findsNothing);
    expect(find.text('Your role (tap to hide)'), findsOneWidget);
  });

  for (final scale in [1.0, 1.3]) {
    testWidgets(
      'card height is the same in every state, at text scale $scale',
      (tester) async {
        final longWord = 'Extraordinarily '.padRight(80, 'long ');
        final unbroken = 'W' * 60;
        final sizes = <Size>[];
        for (final (isImposter, word, hidden) in [
          (false, 'Cat', false),
          (false, 'Cat', true),
          (true, 'Cat', false),
          (true, 'Cat', true),
          (false, longWord, false),
          (false, unbroken, false),
        ]) {
          await tester.pumpWidget(
            onlineRoundApp(
              textScale: scale,
              child: Center(
                child: SizedBox(
                  width: 200,
                  child: CharacterCard(
                    isImposter: isImposter,
                    word: word,
                    hidden: hidden,
                    onToggle: () {},
                  ),
                ),
              ),
            ),
          );
          expect(tester.takeException(), isNull);
          sizes.add(tester.getSize(find.byType(CharacterCard)));
        }
        expect(sizes.toSet(), hasLength(1));
      },
    );
  }

  testWidgets('tapping the card asks to toggle it', (tester) async {
    var taps = 0;
    await tester.pumpWidget(_card(isImposter: false, onToggle: () => taps++));
    await tester.tap(find.byType(CharacterCard));
    expect(taps, 1);
  });

  testWidgets('a compact card is smaller, still identical', (tester) async {
    await tester.pumpWidget(_card(isImposter: false, hidden: true));
    final normal = tester.getSize(find.byType(CharacterCard));

    await tester.pumpWidget(
      _card(isImposter: false, hidden: true, compact: true),
    );
    final compact = tester.getSize(find.byType(CharacterCard));
    final label = _label(tester);
    final pixels = await _pixels(tester);
    expect(compact.height, lessThan(normal.height));

    await tester.pumpWidget(
      _card(isImposter: true, hidden: true, compact: true),
    );
    expect(tester.getSize(find.byType(CharacterCard)), compact);
    expect(_label(tester), label);
    expect(await _pixels(tester), pixels);

    for (final imposter in [false, true]) {
      await tester.pumpWidget(
        _card(isImposter: imposter, word: 'W' * 60, compact: true),
      );
      expect(tester.takeException(), isNull);
      expect(tester.getSize(find.byType(CharacterCard)), compact);
    }
  });
}
