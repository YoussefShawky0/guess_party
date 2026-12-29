import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/google_interstitial_ad_service.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/store_service.dart';

const removeAds = StoreProduct.removeAds;
const pass = StoreProduct.partyPass;
const pack = StoreProduct.avatarPack01;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const allowed = StoreSnapshot(ownership: OwnershipStatus.confirmed);
  const gateCases = [
    (
      'confirmed ad removal',
      StoreSnapshot(ownership: OwnershipStatus.confirmed, owned: {removeAds}),
      false,
    ),
    (
      'cached Party Pass',
      StoreSnapshot(ownership: OwnershipStatus.cached, owned: {pass}),
      false,
    ),
    ('first check', StoreSnapshot(), false),
    (
      'ad removal pending',
      StoreSnapshot(ownership: OwnershipStatus.confirmed, pending: {removeAds}),
      false,
    ),
    (
      'Party Pass pending',
      StoreSnapshot(ownership: OwnershipStatus.cached, pending: {pass}),
      false,
    ),
    (
      'ad removal checkout',
      StoreSnapshot(ownership: OwnershipStatus.confirmed, buying: removeAds),
      false,
    ),
    (
      'Party Pass checkout',
      StoreSnapshot(ownership: OwnershipStatus.cached, buying: pass),
      false,
    ),
    ('confirmed without ad removal', allowed, true),
    (
      'cached without ad removal',
      StoreSnapshot(ownership: OwnershipStatus.cached),
      true,
    ),
    (
      'pack ownership and checkout',
      StoreSnapshot(
        ownership: OwnershipStatus.confirmed,
        owned: {pack},
        buying: StoreProduct.avatarPack02,
      ),
      true,
    ),
    (
      'pack pending',
      StoreSnapshot(ownership: OwnershipStatus.confirmed, pending: {pack}),
      true,
    ),
  ];

  for (final (name, snapshot, expected) in gateCases) {
    test(
      'ad gate: $name',
      () => expect(canShowInterstitial(snapshot), expected),
    );
  }

  late _Store store;
  late _Consent consent;
  late _Ads gateway;
  late GoogleInterstitialAdService ads;

  setUp(() {
    store = _Store(allowed);
    consent = _Consent();
    gateway = _Ads();
    ads = GoogleInterstitialAdService(
      adUnitId: 'fake',
      store: store,
      consent: consent,
      gateway: gateway,
      coordinator: MobileAdsCoordinator(),
    );
  });

  tearDown(() async {
    await ads.dispose();
    await store.dispose();
  });

  test(
    'does not preload during the first check or while ads are owned',
    () async {
      store.update(const StoreSnapshot());
      await ads.initialize();
      await ads.showAfterGameIfReady();
      expect(gateway.loads, 0);

      store.update(allowed.copyWith(owned: {removeAds}));
      await _flush();
      ads.preload();
      await ads.showAfterGameIfReady();
      expect(gateway.loads, 0);

      store.update(allowed);
      await _flush();
      expect(gateway.loads, 1);
    },
  );

  test('drops a loaded ad as soon as ad removal becomes owned', () async {
    await ads.initialize();
    final ad = _LoadedAd();
    gateway.loaded.complete(ad);
    await _flush();
    store.update(allowed.copyWith(owned: {removeAds}));
    await _flush();
    expect(ad.disposals, 1);
    expect(gateway.loads, 1);
    await ads.showAfterGameIfReady();
    expect(ad.shows, 0);
  });

  test(
    'disposes an ad that finishes loading after ownership changes',
    () async {
      await ads.initialize();
      await _flush();
      expect(gateway.loads, 1);
      store.update(allowed.copyWith(owned: {pass}));
      final ad = _LoadedAd();
      gateway.loaded.complete(ad);
      await _flush();
      expect(ad.disposals, 1);
      expect(gateway.loads, 1);
      await ads.showAfterGameIfReady();
      expect(ad.shows, 0);
    },
  );

  test(
    'synchronous check uses current ownership even before the stream fires',
    () async {
      await ads.dispose();
      ads = GoogleInterstitialAdService(
        adUnitId: 'fake',
        store: store,
        consent: consent,
        gateway: gateway,
        now: () {
          store.update(allowed.copyWith(owned: {pass}));
          return DateTime(2026);
        },
      );
      await ads.initialize();
      final ad = _LoadedAd();
      gateway.loaded.complete(ad);
      await _flush();

      await ads.showAfterGameIfReady();
      expect(ad.shows, 0);
      expect(ad.disposals, 1);
      expect(ads.hasShownAd, isFalse);
    },
  );

  test(
    'marks actual display, resolves on dismissal and preloads again',
    () async {
      await ads.initialize();
      final ad = _LoadedAd();
      gateway.loaded.complete(ad);
      await _flush();
      expect(ads.hasShownAd, isFalse);

      var finished = false;
      final showing = ads.showAfterGameIfReady().then((_) => finished = true);
      await _flush();
      expect(ad.shows, 1);
      expect(finished, isFalse);
      expect(ads.hasShownAd, isFalse);
      ad.onShown!();
      expect(ads.hasShownAd, isTrue);
      ad.onClosed!();
      await showing;
      await _flush();
      expect(ad.disposals, 1);
      expect(gateway.loads, 2);
    },
  );

  group('an ad that never reports back', () {
    Future<_LoadedAd> loadAd(WidgetTester tester) async {
      await ads.initialize();
      final ad = _LoadedAd();
      gateway.loaded.complete(ad);
      await tester.runAsync(_flush);
      return ad;
    }

    testWidgets('that never appears does not freeze the screen', (
      tester,
    ) async {
      final ad = await loadAd(tester);
      var finished = false;
      unawaited(ads.showAfterGameIfReady().then((_) => finished = true));
      await tester.pump(const Duration(seconds: 5));
      expect(finished, isFalse);

      await tester.pump(const Duration(seconds: 6));

      expect(finished, isTrue);
      expect(ad.disposals, 1);
      expect(ads.hasShownAd, isFalse);
    });

    testWidgets('that is being watched is never cut off', (tester) async {
      final ad = await loadAd(tester);
      var finished = false;
      unawaited(ads.showAfterGameIfReady().then((_) => finished = true));
      await tester.runAsync(_flush);
      ad.onShown!();

      await tester.pump(const Duration(minutes: 3));

      expect(finished, isFalse);
    });

    testWidgets('that left the app open without a dismiss call ends', (
      tester,
    ) async {
      final ad = await loadAd(tester);
      var finished = false;
      unawaited(ads.showAfterGameIfReady().then((_) => finished = true));
      await tester.runAsync(_flush);
      ad.onShown!();
      final binding = tester.binding;
      _away(binding);
      await tester.pump(const Duration(seconds: 30));
      expect(finished, isFalse);

      _back(binding);
      await tester.pump(const Duration(seconds: 2));
      expect(finished, isFalse);

      await tester.pump(const Duration(seconds: 3));
      expect(finished, isTrue);
    });

    testWidgets('that is resumed under the ad on iOS keeps waiting', (
      tester,
    ) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      try {
        final ad = await loadAd(tester);
        var finished = false;
        unawaited(ads.showAfterGameIfReady().then((_) => finished = true));
        await tester.runAsync(_flush);
        ad.onShown!();
        final binding = tester.binding;
        _away(binding);
        _back(binding);

        await tester.pump(const Duration(seconds: 30));

        expect(finished, isFalse);
      } finally {
        debugDefaultTargetPlatformOverride = null;
      }
    });

    testWidgets('whose show call hangs still ends by the limit', (
      tester,
    ) async {
      final ad = await loadAd(tester);
      ad.hang = true;
      var finished = false;
      unawaited(ads.showAfterGameIfReady().then((_) => finished = true));
      await tester.pump(const Duration(seconds: 11));

      expect(finished, isTrue);
    });

    testWidgets('that is hidden again right after a resume keeps waiting', (
      tester,
    ) async {
      final ad = await loadAd(tester);
      var finished = false;
      unawaited(ads.showAfterGameIfReady().then((_) => finished = true));
      await tester.runAsync(_flush);
      ad.onShown!();
      final binding = tester.binding;
      _away(binding);
      _back(binding);
      await tester.pump(const Duration(seconds: 2));
      _away(binding);

      await tester.pump(const Duration(seconds: 30));

      expect(finished, isFalse);
    });
  });

  test('drops a loaded ad when the ad privacy choice turns ads off', () async {
    await ads.initialize();
    final ad = _LoadedAd();
    gateway.loaded.complete(ad);
    await _flush();

    consent.allowed = false;
    consent.controller.add(false);
    await _flush();

    expect(ad.disposals, 1);
    await ads.showAfterGameIfReady();
    expect(ad.shows, 0);
    expect(
      gateway.loads,
      1,
      reason: 'no new request while ads are not allowed',
    );
  });

  test(
    'disposes an ad that finishes loading after ads were turned off',
    () async {
      await ads.initialize();
      await _flush();
      expect(gateway.loads, 1);

      consent.allowed = false;
      consent.controller.add(false);
      final ad = _LoadedAd();
      gateway.loaded.complete(ad);
      await _flush();

      expect(ad.disposals, 1);
      await ads.showAfterGameIfReady();
      expect(ad.shows, 0);
    },
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

class _Consent implements AdConsentService {
  final controller = StreamController<bool>.broadcast();
  bool allowed = true;

  @override
  Stream<bool> get changes => controller.stream;

  @override
  Future<bool> gather() async => allowed;

  @override
  Future<bool> privacyOptionsRequired() async => false;

  @override
  Future<void> showPrivacyOptions() async {}
}

class _Store implements StoreService {
  _Store(this.current);

  @override
  StoreSnapshot current;
  final controller = StreamController<StoreSnapshot>.broadcast();

  void update(StoreSnapshot snapshot) {
    current = snapshot;
    controller.add(snapshot);
  }

  @override
  Stream<StoreSnapshot> get changes => controller.stream;

  @override
  Stream<StoreOutcome> get outcomes => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> restore() async => false;

  @override
  Future<void> buy(StoreProduct product) async {}

  @override
  Future<void> dispose() => controller.close();
}

class _Ads implements InterstitialAdGateway {
  int loads = 0;
  final loaded = Completer<LoadedInterstitial>();

  @override
  Future<void> initialize() async {}

  @override
  Future<LoadedInterstitial> load(String adUnitId) {
    loads++;
    return loads == 1 ? loaded.future : Completer<LoadedInterstitial>().future;
  }
}

class _LoadedAd implements LoadedInterstitial {
  int shows = 0;
  int disposals = 0;
  bool hang = false;
  VoidCallback? onShown;
  VoidCallback? onClosed;

  @override
  Future<void> show({
    required VoidCallback onShown,
    required VoidCallback onClosed,
  }) async {
    shows++;
    this.onShown = onShown;
    this.onClosed = onClosed;
    if (hang) await Completer<void>().future;
  }

  @override
  Future<void> dispose() async => disposals++;
}

void _away(TestWidgetsFlutterBinding binding) {
  for (final state in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    binding.handleAppLifecycleStateChanged(state);
  }
}

void _back(TestWidgetsFlutterBinding binding) {
  for (final state in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    binding.handleAppLifecycleStateChanged(state);
  }
}
