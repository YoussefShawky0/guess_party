import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/data/store_selection.dart';

void main() {
  const cases = [
    (AppEnvironment.production, 'production', StoreKind.play),
    (AppEnvironment.production, 'staging', StoreKind.disabled),
    (AppEnvironment.production, null, StoreKind.disabled),
    (AppEnvironment.staging, 'production', StoreKind.disabled),
    (AppEnvironment.development, 'production', StoreKind.disabled),
    (AppEnvironment.development, 'development', StoreKind.test),
    (AppEnvironment.staging, 'staging', StoreKind.test),
    (AppEnvironment.staging, null, StoreKind.test),
  ];

  for (final (environment, flavor, kind) in cases) {
    test('${environment.name} with flavor $flavor selects ${kind.name}', () {
      for (final adsEnabled in [true, false]) {
        expect(
          selectStore(
            platform: TargetPlatform.android,
            environment: environment,
            appFlavor: flavor,
            adsEnabled: adsEnabled,
          ),
          (kind: kind, adsEnabled: adsEnabled),
        );
      }
    });
  }

  test('unsupported platforms and web disable the store and ads', () {
    for (final platform in [
      null,
      ...TargetPlatform.values.where(
        (platform) => platform != TargetPlatform.android,
      ),
    ]) {
      expect(
        selectStore(
          platform: platform,
          environment: AppEnvironment.production,
          appFlavor: 'production',
          adsEnabled: true,
        ),
        (kind: StoreKind.disabled, adsEnabled: false),
      );
    }
  });
}
