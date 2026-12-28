import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:guess_party/core/services/app_version_service.dart';

/// Asks the server for the minimum version and keeps only the last good
/// answer, in memory.
///
/// Nothing here can block a player by accident: with no readable installed
/// version, no platform to ask for, or no good answer yet, [updateRequired] is
/// false. A later good answer replaces an older one both ways.
class RemoteAppVersionService extends ChangeNotifier
    implements AppVersionService {
  RemoteAppVersionService({
    required MinimumVersionRemote remote,
    required Future<String?> Function() installedVersion,
    required String? platform,
    DateTime Function() now = DateTime.now,
    this.firstTimeout = const Duration(seconds: 2),
    this.laterTimeout = const Duration(seconds: 5),
    this.staleAfter = const Duration(minutes: 30),
  }) : _remote = remote,
       _installedVersion = installedVersion,
       _platform = platform,
       _now = now;

  /// The first ask of the app start. A slower answer is dropped.
  final Duration firstTimeout;

  /// Asks after the first: on resume and by hand.
  final Duration laterTimeout;

  /// How old the last good answer may be before a resume asks again.
  final Duration staleAfter;

  final MinimumVersionRemote _remote;
  final Future<String?> Function() _installedVersion;
  final String? _platform;
  final DateTime Function() _now;

  bool _required = false;
  bool _asked = false;
  bool _disposed = false;
  DateTime? _lastGood;
  Future<bool>? _running;

  @override
  bool get updateRequired => _required;

  @override
  void onResume() {
    final last = _lastGood;
    if (last == null || _now().difference(last) > staleAfter) {
      unawaited(check());
    }
  }

  @override
  Future<bool> check() =>
      _running ??= _ask().whenComplete(() => _running = null);

  Future<bool> _ask() async {
    final platform = _platform;
    if (platform == null) return false;
    final timeout = _asked ? laterTimeout : firstTimeout;
    _asked = true;
    try {
      final installed = await _installedVersion().timeout(timeout);
      if (installed == null || parseAppVersion(installed) == null) return false;
      final answer = await _remote.fetchMinimum(platform).timeout(timeout);
      if (answer is! String || parseAppVersion(answer) == null) return false;
      _lastGood = _now();
      final required = isBelowMinimum(installed, answer);
      if (required != _required) {
        _required = required;
        if (!_disposed) notifyListeners();
      }
      return true;
    } catch (_) {
      // No network, a missing function or a late answer: nobody is blocked.
      return false;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
