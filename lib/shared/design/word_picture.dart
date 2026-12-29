import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/word_picture_ids.dart';

/// Shows a word's picture when available, or its emoji.
class WordPicture extends StatelessWidget {
  const WordPicture({
    super.key,
    required this.wordId,
    required this.emoji,
    required this.pictureSize,
    required this.emojiSize,
  });

  final String wordId;
  final String emoji;
  final double pictureSize;
  final double emojiSize;

  @override
  Widget build(BuildContext context) {
    final fallback = Text(
      emoji,
      style: TextStyle(fontSize: emojiSize, height: 1.1),
    );
    if (!wordPictureIds.contains(wordId)) return fallback;

    return Image.asset(
      'assets/words/$wordId.png',
      width: pictureSize,
      height: pictureSize,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
