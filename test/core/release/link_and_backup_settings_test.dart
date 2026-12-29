import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final manifest = File(
    'android/app/src/main/AndroidManifest.xml',
  ).readAsStringSync();
  final plist = File('ios/Runner/Info.plist').readAsStringSync();

  test('Android links never reach the router', () {
    expect(
      manifest,
      matches(
        RegExp(
          r'<meta-data\s+android:name="flutter_deeplinking_enabled"\s+android:value="false"\s*/>',
        ),
      ),
    );
  });

  test('iOS links never reach the router', () {
    expect(
      plist,
      matches(RegExp(r'<key>FlutterDeepLinkingEnabled</key>\s*<false/>')),
    );
  });

  test('the manifest points to both backup rule files', () {
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
  });

  test('Android 12 and newer: the login stays out of cloud backup only', () {
    final rules = File(
      'android/app/src/main/res/xml/data_extraction_rules.xml',
    ).readAsStringSync();
    final cloud = RegExp(
      r'<cloud-backup[^>]*>(.*?)</cloud-backup>',
      dotAll: true,
    ).firstMatch(rules)!.group(1)!;
    expect(
      cloud,
      contains(
        '<exclude domain="sharedpref" path="FlutterSharedPreferences.xml"',
      ),
    );
    // No device-transfer section means everything moves to a new phone.
    expect(rules, isNot(contains('<device-transfer')));
  });

  test('Android 8.1 and older: the login is never saved', () {
    final rules = File(
      'android/app/src/main/res/xml/backup_rules.xml',
    ).readAsStringSync();
    expect(
      rules,
      contains(
        '<exclude domain="sharedpref" path="FlutterSharedPreferences.xml"',
      ),
    );
    expect(rules, isNot(contains('<include')));
  });

  test(
    'Android 9 to 11: the login moves only to a new phone, not to the cloud',
    () {
      final rules = File(
        'android/app/src/main/res/xml-v28/backup_rules.xml',
      ).readAsStringSync();
      expect(
        rules,
        matches(
          RegExp(
            r'<include\s+domain="sharedpref"\s+path="FlutterSharedPreferences.xml"\s+requireFlags="deviceToDeviceTransfer"\s*/>',
          ),
        ),
      );
    },
  );
}
