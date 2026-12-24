import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';

void main() {
  test('blank rows have no issue and do not count toward four', () {
    final empty = checkLocalRoster([]);
    final partial = checkLocalRoster([' أحمد ', ' \t ', 'مريم', '']);

    expect(empty.missingPlayers, 4);
    expect(partial.issues, [null, null, null, null]);
    expect(partial.missingPlayers, 2);
    expect(partial.isReady, isFalse);
  });

  test('four distinct Arabic names fill the roster despite blank rows', () {
    final result = checkLocalRoster([' أحمد ', '', 'مريم', 'نور', 'علي']);

    expect(result.issues, everyElement(isNull));
    expect(result.missingPlayers, 0);
    expect(result.isReady, isTrue);
  });

  test('length uses code points and accepts both inclusive boundaries', () {
    final result = checkLocalRoster([
      ' 😀 ',
      '😀😀',
      '😀' * 20,
      '😀' * 21,
      ' ي ',
      'لي',
    ]);

    expect(result.issues, [
      LocalNameIssue.tooShort,
      null,
      null,
      LocalNameIssue.tooLong,
      LocalNameIssue.tooShort,
      null,
    ]);
    expect(result.missingPlayers, 0);
    expect(result.isReady, isFalse);
  });

  test('trim and lowercase mark every later repeat, including Arabic', () {
    final result = checkLocalRoster([
      ' Lina ',
      'lina',
      'LINA ',
      'نور',
      ' نور ',
      '  ',
    ]);

    expect(result.issues, [
      null,
      LocalNameIssue.duplicate,
      LocalNameIssue.duplicate,
      null,
      LocalNameIssue.duplicate,
      null,
    ]);
    expect(result.missingPlayers, 0);
    expect(result.isReady, isFalse);
  });

  test('nonblank invalid rows count and later repeats are duplicates', () {
    final result = checkLocalRoster([' x ', 'X', '']);

    expect(result.issues, [
      LocalNameIssue.tooShort,
      LocalNameIssue.duplicate,
      null,
    ]);
    expect(result.missingPlayers, 2);
  });
}
