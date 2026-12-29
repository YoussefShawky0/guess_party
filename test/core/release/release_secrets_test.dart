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
      r'if \(isProductionReleaseTask && productionAdMobAppId == null\) \{\s*throw GradleException\(',
    );
    expect(gradle, matches(check));
    expect(gradle, isNot(contains('production uses the AdMob test app ID')));
  });

  test('development and staging keep the test AdMob app ID', () {
    expect(
      RegExp(
        r'manifestPlaceholders\["admobAppId"\] = testAdMobAppId',
      ).allMatches(gradle).length,
      2,
    );
  });
}
