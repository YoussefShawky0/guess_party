import 'package:guess_party/core/config/app_config.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

const settingsInternalConfig = AppConfig(
  environment: AppEnvironment.development,
  distribution: AppDistribution.internal,
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'sb_publishable_test',
  sentryDsn: null,
  sentryTracesSampleRate: 0,
  sentryRelease: null,
  sentryDist: null,
);

const settingsPlayConfig = AppConfig(
  environment: AppEnvironment.production,
  distribution: AppDistribution.play,
  supabaseUrl: 'https://example.supabase.co',
  supabasePublishableKey: 'sb_publishable_test',
  sentryDsn: null,
  sentryTracesSampleRate: 0,
  sentryRelease: null,
  sentryDist: null,
);

void mockSettingsPlatform() {
  SharedPreferences.setMockInitialValues({});
  PackageInfo.setMockInitialValues(
    appName: 'Guess Party',
    packageName: 'com.youssefshawky.guessparty',
    version: '1.0.0',
    buildNumber: '1',
    buildSignature: '',
    installerStore: null,
  );
}
