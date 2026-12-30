import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('release CI does not opt out of AdMob', () {
    final workflow = File('.github/workflows/release.yml').readAsStringSync();
    expect(workflow, isNot(contains('GUESS_PARTY_NO_ADS')));
  });

  test('Gradle rejects missing AdMob unless the release opts out', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(
      gradle,
      contains(
        RegExp(
          r'if \(!noAds && productionAdMobAppId == null\)\s*\{\s*'
          r'throw GradleException\("admobAppId is not set in key\.properties\."\)',
        ),
      ),
    );
    expect(gradle, contains('if (noAds && productionAdMobAppId != null)'));
  });

  test('owner configuration, build number and output are ignored', () async {
    final result = await Process.run('git', [
      'check-ignore',
      '--no-index',
      '--',
      'config/play.local.json',
      'config/play-build-number.local.txt',
      'release-kit/aab/example.aab',
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    expect(
      result.stdout.toString().trim().split(RegExp(r'\r?\n')),
      hasLength(3),
    );
  });
}
