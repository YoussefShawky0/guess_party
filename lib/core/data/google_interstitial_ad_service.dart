import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart'
    show AppLifecycleListener, AppLifecycleState;
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/store_service.dart';

bool canShowInterstitial(StoreSnapshot store) {
  const adRemovalProducts = {StoreProduct.removeAds, StoreProduct.partyPass};
  return !store.noAds &&
      store.ownership != OwnershipStatus.checking &&
      !store.pending.any(adRemovalProducts.contains) &&
      !adRemovalProducts.contains(store.buying);
}

abstract interface class InterstitialAdGateway {
  Future<void> initialize();
  Future<LoadedInterstitial> load(String adUnitId);
}

abstract interface class LoadedInterstitial {
  Future<void> show({
    required VoidCallback onShown,
    required VoidCallback onClosed,
  });

  Future<void> dispose();
}

class GoogleInterstitialAdService implements InterstitialAdService {
  GoogleInterstitialAdService({
    required String adUnitId,
    required AdConsentService consent,
    required StoreService store,
    InterstitialAdGateway? gateway,
    MobileAdsCoordinator? coordinator,
    AdFrequencyPolicy policy = const AdFrequencyPolicy(),
    DateTime Function() now = DateTime.now,
  }) : _adUnitId = adUnitId,
       _consent = consent,
       _store = store,
       _coordinator = coordinator ?? MobileAdsCoordinator.shared,
       _gateway =
           gateway ??
           _GoogleInterstitialAdGateway(
             coordinator ?? MobileAdsCoordinator.shared,
           ),
       _policy = policy,
       _now = now;

  final String _adUnitId;
  final AdConsentService _consent;
  final StoreService _store;
  final InterstitialAdGateway _gateway;
  final MobileAdsCoordinator _coordinator;
  final AdFrequencyPolicy _policy;
  final DateTime Function() _now;

  static const _appearTimeout = Duration(seconds: 10);
  static const _resumeGrace = Duration(seconds: 5);

  Future<void>? _initialization;
  StreamSubscription<StoreSnapshot>? _storeChanges;
  StreamSubscription<bool>? _consentChanges;
  bool _sdkReady = false;
  bool _loading = false;
  bool _showing = false;
  bool _disposed = false;
  int _ownershipChanges = 0;
  LoadedInterstitial? _ad;
  DateTime? _lastShownAt;
  int _gamesSinceLastAd = 0;

  @override
  bool get hasShownAd => _lastShownAt != null;

  @override
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (_disposed) return;
    try {
      _storeChanges = _store.changes.listen((snapshot) {
        if (snapshot.noAds) {
          _ownershipChanges++;
          _dropLoadedAd();
        } else {
          preload();
        }
      });
      _consentChanges = _consent.changes.listen((allowed) {
        if (allowed) {
          preload();
        } else {
          // Also invalidates a load in flight, like ad removal does.
          _ownershipChanges++;
          _dropLoadedAd();
        }
      });
      if (!await _consent.gather() || _disposed) return;
      await _gateway.initialize();
      _sdkReady = true;
      preload();
    } catch (error) {
      debugPrint('Ads disabled for this session: $error');
    }
  }

  @override
  void preload() {
    if (_disposed ||
        !_sdkReady ||
        _loading ||
        _ad != null ||
        !canShowInterstitial(_store.current)) {
      return;
    }
    _loading = true;
    unawaited(_load());
  }

  Future<void> _load() async {
    final ownershipChanges = _ownershipChanges;
    var invalidated = false;
    try {
      if (!await _consent.gather() ||
          _disposed ||
          !canShowInterstitial(_store.current)) {
        return;
      }
      final ad = await _gateway.load(_adUnitId);
      invalidated = ownershipChanges != _ownershipChanges;
      if (_disposed || _store.current.noAds || invalidated) {
        await _disposeAd(ad);
      } else {
        _ad = ad;
      }
    } catch (error) {
      debugPrint('Interstitial failed to load: $error');
    } finally {
      _loading = false;
      // Ownership can be revoked again while the invalidated load is running.
      if (invalidated) preload();
    }
  }

  void _dropLoadedAd() {
    final ad = _ad;
    _ad = null;
    if (ad != null) unawaited(_disposeAd(ad));
  }

  Future<void> _disposeAd(LoadedInterstitial ad) async {
    try {
      await ad.dispose();
    } catch (_) {
      // Platform cleanup cannot delay navigation.
    }
  }

  @override
  Future<void> showAfterGameIfReady() async {
    if (_disposed || _showing) return;
    _gamesSinceLastAd++;
    if (!canShowInterstitial(_store.current)) {
      if (_store.current.noAds) _dropLoadedAd();
      return;
    }
    final ad = _ad;
    if (ad == null) {
      preload();
      return;
    }
    if (!_policy.shouldShow(
      now: _now(),
      lastShownAt: _lastShownAt,
      gamesSinceLastAd: _gamesSinceLastAd,
    )) {
      return;
    }

    final release = _coordinator.tryAcquire();
    if (release == null) return;

    _ad = null;
    _showing = true;
    final closed = Completer<void>();
    Timer? appearTimer;
    Timer? resumeTimer;
    AppLifecycleListener? lifecycle;
    void finish() {
      if (closed.isCompleted) return;
      appearTimer?.cancel();
      resumeTimer?.cancel();
      lifecycle?.dispose();
      _showing = false;
      release();
      unawaited(_disposeAd(ad));
      closed.complete();
      preload();
    }

    // The screen waits for this future, and the SDK may never call back.
    appearTimer = Timer(_appearTimeout, finish);

    // Read the synchronous snapshot immediately before invoking the SDK.
    if (!canShowInterstitial(_store.current)) {
      finish();
      return;
    }
    // Not awaited: a show() that never returns must still end by the limit.
    unawaited(
      Future<void>.sync(
        () => ad.show(
          onShown: () {
            _lastShownAt = _now();
            _gamesSinceLastAd = 0;
            appearTimer?.cancel();
            // A watched ad may run long. On Android the ad is its own screen, so
            // an app that is back in front for a while without a dismiss call
            // means the call got lost. On iOS the app is resumed under the ad.
            if (closed.isCompleted ||
                defaultTargetPlatform != TargetPlatform.android) {
              return;
            }
            lifecycle = AppLifecycleListener(
              onStateChange: (state) {
                resumeTimer?.cancel();
                resumeTimer = state == AppLifecycleState.resumed
                    ? Timer(_resumeGrace, finish)
                    : null;
              },
            );
          },
          onClosed: finish,
        ),
      ).catchError((Object _) => finish()),
    );
    return closed.future;
  }

  Future<void> dispose() async {
    _disposed = true;
    _dropLoadedAd();
    await _storeChanges?.cancel();
    await _consentChanges?.cancel();
  }
}

class _GoogleInterstitialAdGateway implements InterstitialAdGateway {
  _GoogleInterstitialAdGateway(this._coordinator);

  final MobileAdsCoordinator _coordinator;

  @override
  Future<void> initialize() => _coordinator.start();

  @override
  Future<LoadedInterstitial> load(String adUnitId) async {
    final result = Completer<LoadedInterstitial>();
    // Attach an error handler to the result before either callback can fire.
    final request = InterstitialAd.load(
      adUnitId: adUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) => result.complete(_GoogleLoadedInterstitial(ad)),
        onAdFailedToLoad: result.completeError,
      ),
    );
    unawaited(
      request.catchError((Object error, StackTrace stack) {
        if (!result.isCompleted) result.completeError(error, stack);
      }),
    );
    return result.future;
  }
}

class _GoogleLoadedInterstitial implements LoadedInterstitial {
  _GoogleLoadedInterstitial(this._ad);
  final InterstitialAd _ad;

  @override
  Future<void> show({
    required VoidCallback onShown,
    required VoidCallback onClosed,
  }) {
    _ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdShowedFullScreenContent: (_) => onShown(),
      onAdDismissedFullScreenContent: (_) => onClosed(),
      onAdFailedToShowFullScreenContent: (_, _) => onClosed(),
    );
    return _ad.show();
  }

  @override
  Future<void> dispose() => _ad.dispose();
}
