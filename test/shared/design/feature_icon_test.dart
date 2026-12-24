import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

void main() {
  test('every feature has its picture, and no picture is unused', () {
    final files = Directory(
      'assets/icons/feature',
    ).listSync().map((f) => f.uri.pathSegments.last).toSet();
    expect(files, {for (final f in GameFeature.values) '${f.name}.png'});
  });
}
