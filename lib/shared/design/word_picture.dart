import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/word_picture_ids.dart';

/// Categories whose words use a category picture when their own is unavailable.
const Set<String> drawnWordCategories = {
  'football_players',
  'islamic_figures',
  'places',
  'daily_products',
  'animals',
  'foods',
  'fruits_vegetables',
  'countries',
  'professions',
  'sports',
  'transport',
  'clothes',
};

/// Shows a word picture, a category picture, or the word's emoji.
class WordPicture extends StatelessWidget {
  const WordPicture({
    super.key,
    required this.wordId,
    required this.category,
    required this.emoji,
    required this.pictureSize,
    required this.emojiSize,
  });

  final String wordId;
  final String category;
  final String emoji;
  final double pictureSize;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    final emojiFallback = Text(
      emoji,
      style: TextStyle(fontSize: emojiSize, height: 1.1),
    );

    Widget picture(String asset, Widget fallback) => Image.asset(
      asset,
      width: pictureSize,
      height: pictureSize,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => fallback,
    );

    final fallback = drawnWordCategories.contains(category)
        ? picture('assets/icons/category/$category.png', emojiFallback)
        : emojiFallback;
    if (!wordPictureIds.contains(wordId)) return fallback;

    return picture('assets/words/$wordId.png', fallback);
  }
}
