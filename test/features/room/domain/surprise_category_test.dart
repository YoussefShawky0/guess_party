import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/domain/surprise_category.dart';

void main() {
  test('each distinct alternative occupies one equally likely index', () {
    const keys = ['animals', 'food', 'animals', 'sports'];

    for (final (index, expected) in ['animals', 'sports'].indexed) {
      final random = _FixedRandom(index);
      expect(
        pickSurpriseCategory(keys, except: 'food', random: random),
        expected,
      );
      expect(random.bounds, [2]);
    }
  });

  test('all keys are eligible when except is absent or inactive', () {
    const keys = ['animals', 'food', 'sports'];

    for (final except in [null, 'inactive']) {
      for (final (index, expected) in keys.indexed) {
        final random = _FixedRandom(index);
        expect(
          pickSurpriseCategory(keys, except: except, random: random),
          expected,
        );
        expect(random.bounds, [3]);
      }
    }
  });

  test('falls back to the only active key when excluded', () {
    final random = _FixedRandom(0);
    expect(
      pickSurpriseCategory(['food'], except: 'food', random: random),
      'food',
    );
    expect(random.bounds, [1]);
    expect(pickSurpriseCategory(['food']), 'food');
  });
}

class _FixedRandom implements Random {
  _FixedRandom(this.index);

  final int index;
  final bounds = <int>[];

  @override
  int nextInt(int max) {
    bounds.add(max);
    return index;
  }

  @override
  bool nextBool() => throw UnsupportedError('nextBool');

  @override
  double nextDouble() => throw UnsupportedError('nextDouble');
}
