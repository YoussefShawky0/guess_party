import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Google Play listing limits, counted in characters.
const _limits = {
  'title.txt': 30,
  'short_description.txt': 80,
  'full_description.txt': 4000,
};

void main() {
  final locales = Directory(
    'store_metadata/android',
  ).listSync().whereType<Directory>().toList();

  test('the Android listing has files to check', () {
    expect(locales, isNotEmpty);
    for (final locale in locales) {
      expect(File('${locale.path}/short_description.txt').existsSync(), isTrue);
      expect(File('${locale.path}/full_description.txt').existsSync(), isTrue);
    }
  });

  for (final locale in locales) {
    for (final entry in _limits.entries) {
      final file = File('${locale.path}/${entry.key}');
      if (!file.existsSync()) continue;
      test('${locale.uri.pathSegments.reversed.skip(1).first}/${entry.key} '
          'fits ${entry.value} characters', () {
        final text = file.readAsStringSync().trimRight();
        expect(text.runes.length, lessThanOrEqualTo(entry.value));
      });
    }
  }
}
