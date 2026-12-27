import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/utils/blocked_text.dart';

final _sqlLiteral = RegExp(r"(U&)?'((?:''|[^'])*)'");
final _unicodeEscape = RegExp(r'\\(?:\+([0-9a-fA-F]{6})|([0-9a-fA-F]{4}))');

Iterable<String> _sqlStrings(String source) =>
    _sqlLiteral.allMatches(source).map((match) {
      final value = match[2]!.replaceAll("''", "'");
      if (match[1] == null) return value;
      return value.replaceAllMapped(
        _unicodeEscape,
        (escape) =>
            String.fromCharCode(int.parse(escape[1] ?? escape[2]!, radix: 16)),
      );
    });

void main() {
  test('the client and migration have the same dictionary', () {
    final migration = File(
      'supabase/migrations/20270104000000_text_filter_and_terms.sql',
    ).readAsStringSync();
    final values = RegExp(
      r'insert into private\.blocked_terms \(term\) values([\s\S]+?)on conflict',
    ).firstMatch(migration);
    expect(values, isNotNull);

    final terms = _sqlStrings(values![1]!).toList();
    expect(terms, unorderedEquals(BlockedText.terms));
    for (final term in terms) {
      expect(BlockedText.contains(term), isTrue, reason: term);
    }
  });

  test('the client matches the pgTAP blocked and allowed examples', () {
    final contracts = File(
      'supabase/tests/text_filter_contracts.test.sql',
    ).readAsStringSync();
    final examples = RegExp(
      r'select value from unnest\(array\[([\s\S]+?)\]\) as examples\(value\)'
      r'\s+where (not )?private\.has_blocked_text\(value\)',
    ).allMatches(contracts).toList();
    expect(examples.map((match) => match[2]), unorderedEquals(['not ', null]));

    for (final group in examples) {
      final blocked = group[2] != null;
      final values = _sqlStrings(group[1]!).toList();
      expect(values, isNotEmpty);
      for (final value in values) {
        expect(BlockedText.contains(value), blocked, reason: value);
      }
    }
  });
}
