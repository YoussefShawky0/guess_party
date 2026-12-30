import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/word_picture.dart';
import 'package:guess_party/shared/design/word_picture_ids.dart';

/// One row of `public.characters` in the seed.
class _Row {
  const _Row(this.id, this.name, this.category, this.active);

  final String id;
  final String name;
  final String category;
  final bool active;
}

final _row = RegExp(
  r"\('([0-9a-f-]{36})'::uuid, '((?:[^']|'')*)', '(?:[^']|'')*', "
  r"'([a-z_]+)', (true|false)",
);

/// The rows of the `insert into public.characters` of the seed.
List<_Row> _seedRows() {
  final sql = File('supabase/seed.sql').readAsStringSync();
  final start = sql.indexOf('INSERT INTO public.characters');
  if (start < 0) throw StateError('characters insert not found');
  return [
    for (final m in _row.allMatches(sql.substring(start)))
      _Row(m[1]!, m[2]!, m[3]!, m[4] == 'true'),
  ];
}

/// Duplicates that are off on the live server (see
/// `20261124000200_character_english_names.sql`) but still active in the seed.
/// They have no word picture and show the category picture.
const _duplicates = {'هالاند', 'بيلكان'};

/// The words that a migration adds without a fixed id, as "category: name".
Set<String> _migrationWords() {
  final sql = File(
    'supabase/migrations/20261124000100_more_categories.sql',
  ).readAsStringSync();
  return {
    for (final m in RegExp(
      r"\('([^']+)', '[^']+', '([a-z_]+)', '(?:easy|medium|hard)'\)",
    ).allMatches(sql))
      '${m[2]}: ${m[1]}',
  };
}

/// The drawings of the later categories: id to "category: name".
Map<String, String> _drawnLater() => {
  for (final f in Directory('tool/art/words').listSync().whereType<File>())
    for (final m in RegExp(
      r"\[\s*'([0-9a-f-]{36})',\s*'([^']+)'",
    ).allMatches(f.readAsStringSync()))
      m[1]!: '${f.uri.pathSegments.last.replaceAll('.js', '')}: ${m[2]}',
};

void main() {
  final rows = _seedRows();
  final drawnLater = _drawnLater();

  test('the seed is read', () {
    expect(rows, isNotEmpty);
  });

  test('the ids are exactly the pictures in assets/words', () {
    final files = {
      for (final f in Directory('assets/words').listSync().whereType<File>())
        f.uri.pathSegments.last.replaceAll('.png', ''),
    };
    expect(wordPictureIds.difference(files), isEmpty, reason: 'no file');
    expect(files.difference(wordPictureIds), isEmpty, reason: 'not listed');
  });

  test('every id is an active word of the seed or of the migration', () {
    final active = {for (final r in rows.where((r) => r.active)) r.id};
    final added = _migrationWords();
    final unknown = wordPictureIds
        .difference(active)
        .where((id) => !added.contains(drawnLater[id]));
    expect(unknown, isEmpty);
  });

  test('every word the migration adds has a picture', () {
    final added = _migrationWords();
    expect(added, hasLength(165));
    expect(added.difference(drawnLater.values.toSet()), isEmpty);
  });

  test('a drawing carries the name its id has in the seed', () {
    final names = {for (final r in rows) r.id: '${r.category}: ${r.name}'};
    for (final MapEntry(key: id, value: word) in drawnLater.entries) {
      if (names[id] case final name?) expect(word, name);
    }
  });

  test('every drawn category has a category picture', () {
    for (final category in drawnWordCategories) {
      final file = File('assets/icons/category/$category.png');
      expect(file.existsSync(), isTrue, reason: file.path);
    }
  });

  test('every active word of a drawn category has a picture', () {
    final missing = [
      for (final r in rows)
        if (r.active &&
            drawnWordCategories.contains(r.category) &&
            !_duplicates.contains(r.name) &&
            !wordPictureIds.contains(r.id))
          '${r.category}: ${r.name}',
    ];
    expect(missing, isEmpty);
  });
}
