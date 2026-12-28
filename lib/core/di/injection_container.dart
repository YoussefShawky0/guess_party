import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/data/audioplayers_cue_player.dart';
import 'package:guess_party/core/data/device_game_feedback.dart';
import 'package:guess_party/core/data/firebase_analytics_service.dart';
import 'package:guess_party/core/data/google_ad_consent_service.dart';
import 'package:guess_party/core/data/google_avatar_trial_service.dart';
import 'package:guess_party/core/data/google_interstitial_ad_service.dart';
import 'package:guess_party/core/data/google_play_store_service.dart';
import 'package:guess_party/core/data/google_rewarded_ad_gateway.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';
import 'package:guess_party/core/data/sentry_crash_reporter.dart';
import 'package:guess_party/core/data/shared_prefs_avatar_trial_storage.dart';
import 'package:guess_party/core/data/store_selection.dart';
import 'package:guess_party/core/data/remote_app_version_service.dart';
import 'package:guess_party/core/data/stored_terms_service.dart';
import 'package:guess_party/core/data/supabase_minimum_version_remote.dart';
import 'package:guess_party/core/data/stored_usage_consent_service.dart';
import 'package:guess_party/core/data/supabase_terms_remote.dart';
import 'package:guess_party/core/data/test_store_service.dart';
import 'package:guess_party/core/data/usage_data_controller.dart';
import 'package:guess_party/core/di/register_auth.dart';
import 'package:guess_party/core/di/register_challenges.dart';
import 'package:guess_party/core/di/register_core.dart';
import 'package:guess_party/core/di/register_cups.dart';
import 'package:guess_party/core/di/register_friends.dart';
import 'package:guess_party/core/di/register_game.dart';
import 'package:guess_party/core/di/register_home.dart';
import 'package:guess_party/core/di/register_room.dart';
import 'package:guess_party/core/di/register_rewards.dart';
import 'package:guess_party/core/di/register_season.dart';
import 'package:guess_party/core/di/register_stats.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/android_app_icon_service.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/services/app_version_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

final sl = GetIt.instance;

/// Sounds and haptics must never stop the app from starting: any failure
/// falls back to silent feedback.
Future<GameFeedback> _createGameFeedback() async {
  try {
    final feedback = DeviceGameFeedback(
      preferences: await SharedPreferences.getInstance(),
      player: AudioplayersCuePlayer(),
    );
    unawaited(feedback.preload());
    return feedback;
  } catch (error, stackTrace) {
    unawaited(Sentry.captureException(error, stackTrace: stackTrace));
    return SilentGameFeedback();
  }
}

/// Analytics is optional: without Firebase defines, or if initialization
/// fails or hangs, the app runs with a no-op service.
Future<AnalyticsService> _createAnalytics(AppConfig config) async {
  if (!config.hasFirebase) return const NoopAnalyticsService();
  try {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: config.firebaseApiKey!,
        appId: config.firebaseAppId!,
        projectId: config.firebaseProjectId!,
        messagingSenderId: config.firebaseMessagingSenderId!,
      ),
    ).timeout(const Duration(seconds: 5));
    // Off until the player agrees: UsageDataController turns it on.
    final service = FirebaseAnalyticsService();
    await service.setCollectionEnabled(false);
    return service;
  } catch (error, stackTrace) {
    unawaited(Sentry.captureException(error, stackTrace: stackTrace));
    return const NoopAnalyticsService();
  }
}

/// A broken preferences store means "not asked", never a failed start.
Future<UsageConsentService> _createUsageConsent() async {
  try {
    return StoredUsageConsentService(await SharedPreferences.getInstance());
  } catch (_) {
    return StoredUsageConsentService(null);
  }
}

/// Like the usage choice: broken preferences only cost the memory of it.
Future<StoredTermsService> _createTerms() async {
  SharedPreferences? preferences;
  try {
    preferences = await SharedPreferences.getInstance();
  } catch (_) {
    preferences = null;
  }
  return StoredTermsService(
    preferences: preferences,
    users: sl<AuthSessionService>(),
    remote: SupabaseTermsRemote(sl<SupabaseClient>()),
  );
}

/// Only Android and iOS builds are ever asked, and never blocked otherwise.
RemoteAppVersionService _createAppVersion() => RemoteAppVersionService(
  remote: SupabaseMinimumVersionRemote(sl<SupabaseClient>()),
  installedVersion: () async => (await PackageInfo.fromPlatform()).version,
  platform: kIsWeb
      ? null
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => 'android',
          TargetPlatform.iOS => 'ios',
          _ => null,
        },
);

@visibleForTesting
void registerStoreAndAds({
  required AppConfig config,
  required TargetPlatform? platform,
  required String? flavor,
}) {
  // Ads are Android-only for now: iOS has no AdMob app ID configured yet.
  final adUnitId = config.adMobInterstitialUnitId;
  final rewardedUnitId = config.adMobRewardedUnitId;
  final selection = selectStore(
    platform: platform,
    environment: config.environment,
    appFlavor: flavor,
    adsEnabled: adUnitId != null,
  );
  final store = switch (selection.kind) {
    StoreKind.play => GooglePlayStoreService(adsEnabled: selection.adsEnabled),
    StoreKind.test => TestStoreService(adsEnabled: selection.adsEnabled),
    StoreKind.disabled => const DisabledStoreService(),
  };
  sl.registerSingleton<StoreService>(
    store,
    dispose: (service) => service.dispose(),
  );
  final rewardedEnabled =
      selection.kind != StoreKind.disabled && rewardedUnitId != null;
  final AdConsentService consent = selection.adsEnabled || rewardedEnabled
      ? GoogleAdConsentService()
      : const NoAdConsentService();
  sl.registerSingleton<AdConsentService>(consent);
  if (selection.adsEnabled && adUnitId != null) {
    final ads = GoogleInterstitialAdService(
      adUnitId: adUnitId,
      consent: consent,
      store: store,
    );
    sl.registerSingleton<InterstitialAdService>(
      ads,
      dispose: (_) => ads.dispose(),
    );
  } else {
    sl.registerSingleton<InterstitialAdService>(
      const DisabledInterstitialAdService(),
    );
  }
  if (rewardedEnabled) {
    sl.registerLazySingleton<AvatarTrialService>(
      () => GoogleAvatarTrialService(
        adUnitId: rewardedUnitId,
        consent: consent,
        store: store,
        users: sl<AuthSessionService>(),
        serverClock: sl(),
        ads: GoogleRewardedAdGateway(),
        storage: SharedPrefsAvatarTrialStorage(),
        coordinator: MobileAdsCoordinator.shared,
        binding: WidgetsBinding.instance,
      ),
      dispose: (service) => service.dispose(),
    );
  } else {
    sl.registerSingleton<AvatarTrialService>(
      const DisabledAvatarTrialService(),
    );
  }
  sl.registerFactory(
    () => StoreCubit(service: sl(), analytics: sl(), trialService: sl()),
  );
}

Future<void> init({required AppConfig config}) async {
  sl.registerSingleton<AppConfig>(config);
  final analytics = await _createAnalytics(config);
  sl.registerSingleton<AnalyticsService>(analytics);
  final consent = await _createUsageConsent();
  sl.registerSingleton<UsageConsentService>(consent);
  sl.registerSingleton<UsageDataController>(
    UsageDataController(
      consent: consent,
      crashReporter: SentryCrashReporter(config),
      analyticsAllowedByBuild: config.analyticsCollectionEnabled,
      setAnalyticsCollection: analytics is FirebaseAnalyticsService
          ? analytics.setCollectionEnabled
          : null,
    ),
    dispose: (controller) => controller.dispose(),
  );
  registerStoreAndAds(
    config: config,
    platform: kIsWeb ? null : defaultTargetPlatform,
    flavor: appFlavor,
  );
  sl.registerSingleton<GameFeedback>(await _createGameFeedback());
  sl.registerLazySingleton<AppIconService>(() => const AndroidAppIconService());
  await registerThemeAndLocale(sl);
  registerSupabaseServices(sl);
  final terms = await _createTerms();
  sl.registerSingleton<TermsService>(terms, dispose: (_) => terms.dispose());
  final appVersion = _createAppVersion();
  sl.registerSingleton<AppVersionService>(
    appVersion,
    dispose: (_) => appVersion.dispose(),
  );
  // Never awaited: the splash does not wait for the version answer.
  unawaited(appVersion.check());
  registerAuthFeature(sl);
  registerHomeFeature(sl);
  registerRoomFeature(sl);
  registerFriendsFeature(sl);
  registerSeasonFeature(sl);
  registerRewardsFeature(sl);
  registerChallengesFeature(sl);
  registerCupsFeature(sl);
  registerStatsFeature(sl);
  registerGameFeature(sl);
}
