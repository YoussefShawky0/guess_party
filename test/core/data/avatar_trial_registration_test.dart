import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/data/google_ad_consent_service.dart';
import 'package:guess_party/core/data/google_avatar_trial_service.dart';
import 'package:guess_party/core/data/google_interstitial_ad_service.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    sl.registerSingleton<AuthSessionService>(_SignedOutSession());
    sl.registerSingleton<ServerClock>(_Clock());
  });

  tearDown(() => sl.reset());

  test(
    'rewarded alone uses real consent and only sells avatar packs',
    () async {
      registerStoreAndAds(
        config: _config(rewarded: true),
        platform: TargetPlatform.android,
        flavor: 'development',
      );
      expect(sl<AdConsentService>(), isA<GoogleAdConsentService>());
      expect(sl<AvatarTrialService>(), isA<GoogleAvatarTrialService>());
      expect(sl<InterstitialAdService>(), isA<DisabledInterstitialAdService>());
      final store = sl<StoreService>();
      await store.initialize();
      expect(store.current.offers.keys.toSet(), {
        StoreProduct.avatarPack01,
        StoreProduct.avatarPack02,
      });
    },
  );

  test(
    'interstitial alone still enables consent and ad-removal offers',
    () async {
      registerStoreAndAds(
        config: _config(interstitial: true),
        platform: TargetPlatform.android,
        flavor: 'development',
      );
      expect(sl<AdConsentService>(), isA<GoogleAdConsentService>());
      expect(sl<AvatarTrialService>(), isA<DisabledAvatarTrialService>());
      expect(sl<InterstitialAdService>(), isA<GoogleInterstitialAdService>());
      final store = sl<StoreService>();
      await store.initialize();
      expect(store.current.offers.keys, containsAll(StoreProduct.values));
    },
  );

  for (final (platform, flavor, rewarded) in [
    (TargetPlatform.android, 'development', false),
    (TargetPlatform.android, 'production', true),
    (TargetPlatform.iOS, 'development', true),
    (null, 'development', true),
  ]) {
    test(
      'trials are disabled for $platform/$flavor with rewarded=$rewarded',
      () {
        registerStoreAndAds(
          config: _config(rewarded: rewarded),
          platform: platform,
          flavor: flavor,
        );
        expect(sl<AvatarTrialService>(), isA<DisabledAvatarTrialService>());
        expect(sl<AdConsentService>(), isA<NoAdConsentService>());
      },
    );
  }
}

AppConfig _config({bool rewarded = false, bool interstitial = false}) =>
    AppConfig(
      environment: AppEnvironment.development,
      distribution: AppDistribution.local,
      supabaseUrl: 'http://localhost',
      supabasePublishableKey: 'unused',
      sentryDsn: null,
      sentryTracesSampleRate: 0,
      sentryRelease: null,
      sentryDist: null,
      adMobRewardedUnitId: rewarded ? 'rewarded' : null,
      adMobInterstitialUnitId: interstitial ? 'interstitial' : null,
    );

class _SignedOutSession implements AuthSessionService {
  @override
  String? get currentUserId => null;
  @override
  Stream<String?> get userIdChanges => const Stream.empty();
  @override
  String get currentUsername => 'Guest';
  @override
  String? get currentEmail => null;
  @override
  bool get isAnonymous => false;
  @override
  bool get isLegacyAccount => false;
  @override
  bool get needsPassword => false;
  @override
  bool get isEmailVerified => false;
  @override
  bool get hasPasswordRecoverySession => false;
  @override
  Stream<AuthLifecycleEvent> get lifecycleEvents => const Stream.empty();
  @override
  Future<void> signOut() async {}
  @override
  void consumePasswordRecoverySession() {}
}

class _Clock implements ServerClock {
  @override
  Future<DateTime> getServerTime() async => DateTime.utc(2026);
}
