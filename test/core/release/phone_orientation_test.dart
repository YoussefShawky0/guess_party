import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final plist = File('ios/Runner/Info.plist').readAsStringSync();
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();

  test('iPhone supports portrait only', () {
    expect(_orientations(plist, 'UISupportedInterfaceOrientations'), [
      'UIInterfaceOrientationPortrait',
    ]);
  });

  test('iPad supports all four orientations', () {
    expect(
      _orientations(plist, 'UISupportedInterfaceOrientations~ipad'),
      unorderedEquals([
        'UIInterfaceOrientationPortrait',
        'UIInterfaceOrientationPortraitUpsideDown',
        'UIInterfaceOrientationLandscapeLeft',
        'UIInterfaceOrientationLandscapeRight',
      ]),
    );
  });

  test('the manifest leaves MainActivity orientation unspecified', () {
    final activity = RegExp(r'<activity(?=\s|>)[^>]*>')
        .allMatches(manifest)
        .map((match) => match.group(0)!)
        .singleWhere(
          (tag) => RegExp(
            r'''\sandroid:name\s*=\s*["'](?:[\w.]+\.)?\.?MainActivity["']''',
          ).hasMatch(tag),
        );
    expect(activity, isNot(matches(r'\sandroid:screenOrientation\s*=')));
  });
}

Iterable<String> _orientations(String plist, String key) {
  final array = RegExp(
    '<key>$key</key>\\s*<array>(.*?)</array>',
    dotAll: true,
  ).allMatches(plist).single.group(1)!;
  return RegExp(
    r'<string>([^<]*)</string>',
  ).allMatches(array).map((match) => match.group(1)!);
}
