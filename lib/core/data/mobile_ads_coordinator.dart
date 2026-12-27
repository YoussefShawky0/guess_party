import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Shared by both ad formats for the lifetime of the app.
class MobileAdsCoordinator {
  MobileAdsCoordinator()
    : _configure = _configureGoogle,
      _initialize = _initializeGoogle;

  @visibleForTesting
  MobileAdsCoordinator.withSdk({
    required Future<void> Function(RequestConfiguration) configure,
    required Future<void> Function() initialize,
  }) : _configure = configure,
       _initialize = initialize;

  static final shared = MobileAdsCoordinator();

  /// The app does not know players' ages and its audience is 13 and older, so
  /// every ad request gets the teen treatment and at most a Teen content
  /// rating.
  static RequestConfiguration get requestConfiguration => RequestConfiguration(
    ageRestrictedTreatment: AgeRestrictedTreatment.teen,
    maxAdContentRating: MaxAdContentRating.t,
  );

  final Future<void> Function(RequestConfiguration) _configure;
  final Future<void> Function() _initialize;
  Future<void>? _starting;
  bool _showing = false;

  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    try {
      // If this fails, no ad is requested: the SDK is never initialised.
      await Future.sync(() => _configure(requestConfiguration));
      await Future.sync(_initialize);
    } catch (_) {
      // The next ad request can try again.
      _starting = null;
      rethrow;
    }
  }

  bool get isShowing => _showing;

  /// Returns a release callback when this caller acquires the full-screen slot.
  void Function()? tryAcquire() {
    if (_showing) return null;
    _showing = true;
    var released = false;
    return () {
      if (released) return;
      released = true;
      _showing = false;
    };
  }

  static Future<void> _configureGoogle(RequestConfiguration configuration) =>
      MobileAds.instance.updateRequestConfiguration(configuration);

  static Future<void> _initializeGoogle() async {
    await MobileAds.instance.initialize();
  }
}
