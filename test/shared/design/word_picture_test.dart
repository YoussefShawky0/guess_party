import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/word_picture.dart';

const _drawnId = '38ce6106-f06f-4cc9-83da-b83435b80601';
const _emoji = '⚽';

Widget _app(String wordId) {
  return MaterialApp(
    home: WordPicture(
      wordId: wordId,
      emoji: _emoji,
      pictureSize: 112,
      emojiSize: 76,
    ),
  );
}

void main() {
  testWidgets('a drawn word decodes its bundled image', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    final context = tester.element(find.byType(Scaffold));

    Object? decodeError;
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/words/$_drawnId.png'),
        context,
        onError: (error, stackTrace) => decodeError = error,
      );
    });
    await tester.pumpWidget(_app(_drawnId));

    expect(decodeError, isNull);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(find.text(_emoji), findsNothing);
  });

  testWidgets('an unknown word shows its emoji', (tester) async {
    await tester.pumpWidget(_app('unknown'));

    final emoji = tester.widget<Text>(find.text(_emoji));
    expect(emoji.style, const TextStyle(fontSize: 76, height: 1.1));
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a missing image falls back to the emoji', (tester) async {
    await tester.pumpWidget(_app(_drawnId));
    final finder = find.byType(Image);
    final image = tester.widget<Image>(finder);
    final fallback = image.errorBuilder!(
      tester.element(finder),
      StateError('Asset missing'),
      null,
    );

    await tester.pumpWidget(MaterialApp(home: fallback));
    expect(find.text(_emoji), findsOneWidget);
  });
}
