import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Shared by both ad formats for the lifetime of the app.
class MobileAdsCoordinator {
  MobileAdsCoordinator({Future<void> Function()? initialize})
    : _initialize = initialize ?? _initializeGoogle;

  static final shared = MobileAdsCoordinator();

  final Future<void> Function() _initialize;
  Future<void>? _starting;
  bool _showing = false;

  Future<void> start() => _starting ??= _start();

  Future<void> _start() async {
    try {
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

  static Future<void> _initializeGoogle() async {
    await MobileAds.instance.initialize();
  }
}
