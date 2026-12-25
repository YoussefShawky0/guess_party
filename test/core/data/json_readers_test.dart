import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/json_readers.dart';

void main() {
  test('wholeCount accepts non-negative integers and whole doubles', () {
    expect(wholeCount(0), 0);
    expect(wholeCount(-0.0), 0);
    expect(wholeCount(3), 3);
    expect(wholeCount(3.0), 3);
  });

  test(
    'wholeCount rejects non-numbers, non-finite values and invalid counts',
    () {
      for (final value in [
        null,
        '3',
        true,
        -1,
        -3.0,
        3.5,
        -0.5,
        double.nan,
        double.infinity,
        double.negativeInfinity,
      ]) {
        expect(wholeCount(value), isNull, reason: 'Input: $value');
      }
    },
  );
}
