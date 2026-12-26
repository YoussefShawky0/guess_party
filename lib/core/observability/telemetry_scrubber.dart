// ignore_for_file: deprecated_member_use

import 'package:sentry_flutter/sentry_flutter.dart';

class TelemetryScrubber {
  static const redacted = '[redacted]';

  static final List<RegExp> _sensitiveKeyPatterns = [
    RegExp('password', caseSensitive: false),
    RegExp('token', caseSensitive: false),
    RegExp('authorization', caseSensitive: false),
    RegExp('cookie', caseSensitive: false),
    RegExp('secret', caseSensitive: false),
    RegExp('service_role', caseSensitive: false),
    RegExp('character_id', caseSensitive: false),
    RegExp('imposter_player_id', caseSensitive: false),
    RegExp(r'(^|_)role($|_)', caseSensitive: false),
    RegExp('chat', caseSensitive: false),
    RegExp('content', caseSensitive: false),
    RegExp('message', caseSensitive: false),
    // Ids (room_id, roomId, voterIds) and names identify players and rooms.
    RegExp(r'(^|_)ids?$', caseSensitive: false),
    RegExp(r'[a-z]Ids?$'),
    RegExp('(user|display|player|nick)_?name', caseSensitive: false),
  ];

  static final List<RegExp> _sensitiveValuePatterns = [
    RegExp(
      r'[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}',
      caseSensitive: false,
    ),
    RegExp(r'sb_secret_[A-Za-z0-9_-]+'),
    RegExp(r'eyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+'),
    RegExp(r'Bearer\s+[A-Za-z0-9._-]+', caseSensitive: false),
  ];

  const TelemetryScrubber();

  SentryEvent? scrubEvent(SentryEvent event, Hint hint) {
    return event.copyWith(
      message: _scrubMessage(event.message),
      extra: _scrubMap(event.extra),
      exceptions: event.exceptions
          ?.map((e) => e.copyWith(value: _scrubString(e.value)))
          .toList(),
      breadcrumbs: event.breadcrumbs
          ?.map(_scrubBreadcrumb)
          .whereType<Breadcrumb>()
          .toList(),
    );
  }

  Breadcrumb? scrubBreadcrumb(Breadcrumb? breadcrumb, Hint hint) {
    return _scrubBreadcrumb(breadcrumb);
  }

  Breadcrumb? _scrubBreadcrumb(Breadcrumb? breadcrumb) {
    if (breadcrumb == null) return null;
    return breadcrumb.copyWith(
      message: _scrubString(breadcrumb.message),
      data: _scrubMap(breadcrumb.data),
    );
  }

  SentryMessage? _scrubMessage(SentryMessage? message) {
    if (message == null) return null;
    return message.copyWith(
      formatted: _scrubString(message.formatted),
      template: _scrubString(message.template),
      params: message.params?.map(_scrubValue).toList(),
    );
  }

  Map<String, dynamic>? _scrubMap(Map<String, dynamic>? value) {
    if (value == null) return null;
    return value.map((key, value) {
      if (_isSensitiveKey(key)) {
        return MapEntry(key, redacted);
      }
      return MapEntry(key, _scrubValue(value));
    });
  }

  dynamic _scrubValue(dynamic value) {
    if (value is Map) {
      return value.map((key, nestedValue) {
        final keyString = key.toString();
        if (_isSensitiveKey(keyString)) {
          return MapEntry(keyString, redacted);
        }
        return MapEntry(keyString, _scrubValue(nestedValue));
      });
    }
    if (value is Iterable) {
      return value.map(_scrubValue).toList();
    }
    if (value is String) {
      return _scrubString(value);
    }
    return value;
  }

  String? _scrubString(String? value) {
    if (value == null) return null;
    var scrubbed = value;
    for (final pattern in _sensitiveValuePatterns) {
      scrubbed = scrubbed.replaceAll(pattern, redacted);
    }
    return scrubbed;
  }

  bool _isSensitiveKey(String key) {
    return _sensitiveKeyPatterns.any((pattern) => pattern.hasMatch(key));
  }
}
