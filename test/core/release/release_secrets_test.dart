import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final workflow = File('.github/workflows/release.yml').readAsStringSync();
  final gradle = File('android/app/build.gradle.kts').readAsStringSync();

  test('the release workflow passes the AdMob app ID into key.properties', () {
    expect(workflow, contains('ADMOB_APP_ID: \${{ secrets.ADMOB_APP_ID }}'));
    expect(workflow, contains('echo "admobAppId=\$ADMOB_APP_ID"'));
  });

  test('the release workflow stops when the AdMob app ID is missing', () {
    expect(
      workflow,
      matches(
        RegExp(
          r'if \[ -z "\$\{ADMOB_APP_ID\}" \]; then\s+echo "[^"]+"\s+exit 78',
        ),
      ),
    );
  });

  test('the release workflow asks for the Play distribution and Sentry', () {
    expect(
      workflow,
      contains(
        'tool/validate_dart_defines.dart "\$production_define_file" --require-play-release',
      ),
    );
  });

  test('a production release build fails without the AdMob app ID', () {
    final check = RegExp(
      r'if \(!noAds && productionAdMobAppId == null\) \{\s*'
      r'throw GradleException\("admobAppId is not set in key\.properties\."\)',
    );
    expect(gradle, matches(check));
    expect(
      gradle,
      matches(
        RegExp(r'if \(isProductionReleaseTask\) \{\s*validateProductionAds\('),
      ),
    );
    expect(gradle, isNot(contains('production uses the AdMob test app ID')));
  });

  test('only the owner build may leave ads out, and never by accident', () {
    expect(gradle, contains('if (noAds && productionAdMobAppId != null)'));
    expect(workflow, isNot(contains('GUESS_PARTY_NO_ADS')));
  });

  test(
    'owner settings, build number and store files stay out of git',
    () async {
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
    },
  );

  test('development and staging keep the test AdMob app ID', () {
    expect(
      RegExp(
        r'manifestPlaceholders\["admobAppId"\] = testAdMobAppId',
      ).allMatches(gradle).length,
      2,
    );
  });
}
