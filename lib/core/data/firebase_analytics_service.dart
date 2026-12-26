import 'dart:async';

import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Sends events to Firebase Analytics. Never throws; failures only leave a
/// Sentry breadcrumb.
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService({FirebaseAnalytics? analytics})
    : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;
  // Off until the consent controller turns it on, so nothing is sent or
  // queued before the player agrees.
  bool _enabled = false;

  Future<void> setCollectionEnabled(bool enabled) async {
    _enabled = enabled;
    try {
      await _analytics.setAnalyticsCollectionEnabled(enabled);
    } catch (error) {
      _breadcrumb('setCollectionEnabled', error);
    }
  }

  @override
  Future<void> log(AnalyticsEvent event) async {
    if (!_enabled) return;
    try {
      await _analytics.logEvent(name: event.name, parameters: event.params);
    } catch (error) {
      _breadcrumb(event.name, error);
    }
  }

  void _breadcrumb(String what, Object error) {
    try {
      unawaited(
        Sentry.addBreadcrumb(
          Breadcrumb(
            category: 'analytics',
            message: 'analytics:$what failed',
            level: SentryLevel.warning,
            data: {'error': error.runtimeType.toString()},
          ),
        ),
      );
    } catch (_) {}
  }
}
