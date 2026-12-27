import 'dart:async';

import 'package:guess_party/core/services/usage_consent_service.dart';

abstract interface class CrashReporter {
  Future<void> start();
  Future<void> stop();
}

/// Turns analytics and crash reports on only while the player agrees, and
/// follows every later change at once.
class UsageDataController {
  UsageDataController({
    required UsageConsentService consent,
    required CrashReporter crashReporter,
    required bool analyticsAllowedByBuild,
    Future<void> Function(bool enabled)? setAnalyticsCollection,
  }) : _consent = consent,
       _crashReporter = crashReporter,
       _analyticsAllowedByBuild = analyticsAllowedByBuild,
       _setAnalyticsCollection = setAnalyticsCollection;

  final UsageConsentService _consent;
  final CrashReporter _crashReporter;
  final bool _analyticsAllowedByBuild;
  final Future<void> Function(bool enabled)? _setAnalyticsCollection;
  // One change at a time, so quick on and off taps cannot overlap.
  Future<void> _applying = Future.value();
  StreamSubscription<UsageConsent>? _changes;

  /// Applies the saved choice, then follows changes. Never throws.
  Future<void> start() {
    _changes ??= _consent.changes.listen((_) => _apply());
    return _apply();
  }

  Future<void> _apply() => _applying = _applying.then((_) => _applyNow());

  Future<void> _applyNow() async {
    final agreed = _consent.agreed;
    try {
      await _setAnalyticsCollection?.call(agreed && _analyticsAllowedByBuild);
    } catch (_) {
      // Reports are optional; a failure here must not reach the player.
    }
    try {
      await (agreed ? _crashReporter.start() : _crashReporter.stop());
    } catch (_) {}
  }

  Future<void> dispose() async => _changes?.cancel();
}
