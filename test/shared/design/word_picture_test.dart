import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/word_picture.dart';

const _drawnId = '38ce6106-f06f-4cc9-83da-b83435b80601';
const _drawnCategory = 'football_players';
const _categoryAsset = 'assets/icons/category/$_drawnCategory.png';
const _emoji = '⚽';

Widget _app(String wordId, {required String category}) {
  return MaterialApp(
    home: WordPicture(
      wordId: wordId,
      category: category,
      emoji: _emoji,
      pictureSize: 112,
      emojiSize: 76,
    ),
  );
}

Future<void> _precacheAsset(WidgetTester tester, String asset) async {
  await tester.pumpWidget(const MaterialApp(home: Scaffold()));
  final context = tester.element(find.byType(Scaffold));

  Object? decodeError;
  await tester.runAsync(() async {
    await precacheImage(
      AssetImage(asset),
      context,
      onError: (error, stackTrace) => decodeError = error,
    );
  });
  expect(decodeError, isNull);
}

void main() {
  testWidgets('a drawn word decodes its bundled image', (tester) async {
    await _precacheAsset(tester, 'assets/words/$_drawnId.png');
    await tester.pumpWidget(_app(_drawnId, category: _drawnCategory));

    expect(
      tester.widget<Image>(find.byType(Image)).image,
      const AssetImage('assets/words/$_drawnId.png'),
    );
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(find.text(_emoji), findsNothing);
  });

  testWidgets('a new word in a drawn category decodes its category picture', (
    tester,
  ) async {
    await _precacheAsset(tester, _categoryAsset);
    await tester.pumpWidget(_app('unknown', category: _drawnCategory));

    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, const AssetImage(_categoryAsset));
    expect(image.width, 112);
    expect(image.height, 112);
    expect(image.excludeFromSemantics, isTrue);
    expect(tester.widget<RawImage>(find.byType(RawImage)).image, isNotNull);
    expect(find.text(_emoji), findsNothing);
  });

  testWidgets('a word of a category without drawings shows its emoji', (
    tester,
  ) async {
    await tester.pumpWidget(_app('unknown', category: 'later_category'));

    final emoji = tester.widget<Text>(find.text(_emoji));
    expect(emoji.style, const TextStyle(fontSize: 76, height: 1.1));
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('a failed drawing falls back to the category picture', (
    tester,
  ) async {
    await tester.pumpWidget(_app(_drawnId, category: _drawnCategory));
    final finder = find.byType(Image);
    final image = tester.widget<Image>(finder);
    final fallback = image.errorBuilder!(
      tester.element(finder),
      StateError('Asset missing'),
      null,
    );

    await tester.pumpWidget(MaterialApp(home: fallback));
    final categoryImage = tester.widget<Image>(finder);
    expect(categoryImage.image, const AssetImage(_categoryAsset));
    expect(find.text(_emoji), findsNothing);

    final emoji = categoryImage.errorBuilder!(
      tester.element(finder),
      StateError('Category asset missing'),
      null,
    );
    await tester.pumpWidget(MaterialApp(home: emoji));
    expect(find.text(_emoji), findsOneWidget);
  });
}
