import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/app_version_service.dart';

void main() {
  group('parseAppVersion', () {
    final table = <String, List<int>?>{
      '1.2.3': [1, 2, 3],
      '0.0.0': [0, 0, 0],
      ' 1.1.1 ': [1, 1, 1],
      '1.1.1-dev': [1, 1, 1],
      '10.20.30-rc.1': [10, 20, 30],
      '1.2': null,
      '1.2.3.4': null,
      '1.2.x': null,
      'v1.2.3': null,
      '1.2.3+4': null,
      '1.2.3-': null,
      '-1.2.3': null,
      '': null,
    };
    table.forEach((text, expected) {
      test('"$text"', () => expect(parseAppVersion(text), expected));
    });
  });

  group('isBelowMinimum', () {
    final table = <(String, String, bool)>[
      ('1.1.1', '1.2.0', true),
      ('1.1.1', '1.1.1', false),
      ('1.1.1', '1.1.0', false),
      ('1.1.1-dev', '1.1.1', false),
      ('1.1.0-dev', '1.1.1', true),
      ('1.9.9', '1.10.0', true),
      ('1.10.0', '1.9.9', false),
      ('2.0.0', '1.99.99', false),
      ('0.9.0', '1.0.0', true),
      ('1.1.1', '0.0.0', false),
      ('1.1.1', 'soon', false),
      ('1.1.1', '', false),
      ('1.1', '2.0.0', false),
      ('beta', '2.0.0', false),
      ('99999999999999999999.0.0', '1.0.0', false),
    ];
    for (final (installed, minimum, expected) in table) {
      test('$installed against $minimum is $expected', () {
        expect(isBelowMinimum(installed, minimum), expected);
      });
    }
  });
}
