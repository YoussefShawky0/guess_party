import 'dart:async';
import 'dart:developer' as developer;

import 'package:guess_party/core/services/server_clock.dart';

class TimeSyncService {
  TimeSyncService(this.clock, {DateTime Function()? wallNow})
    : _wallNow = wallNow ?? DateTime.now;

  final ServerClock clock;
  final DateTime Function() _wallNow;
  final _stopwatch = Stopwatch()..start();

  DateTime? _wallAnchor;
  DateTime? _serverAnchor;
  Duration _elapsedAnchor = Duration.zero;
  Duration _nextJumpSync = Duration.zero;
  Future<bool>? _pendingSync;

  DateTime get serverTime {
    final wall = _wallNow().toUtc();
    final server = _serverAnchor;
    if (server == null) return wall;

    final elapsed = _stopwatch.elapsed;
    final sinceSync = elapsed - _elapsedAnchor;
    final drift = wall.difference(_wallAnchor!) - sinceSync;
    if (drift.abs() > const Duration(seconds: 2) && elapsed >= _nextJumpSync) {
      _nextJumpSync = elapsed + const Duration(seconds: 15);
      unawaited(syncWithServer());
    }
    return server.add(sinceSync);
  }

  Future<bool> syncWithServer({int maxRetries = 3}) => _pendingSync ??= _sync(
    maxRetries,
  ).whenComplete(() => _pendingSync = null);

  Future<bool> _sync(int maxRetries) async {
    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final before = _stopwatch.elapsed;
        final server = await clock.getServerTime();
        final after = _stopwatch.elapsed;
        _wallAnchor = _wallNow().toUtc();
        _elapsedAnchor = after;
        _serverAnchor = server.toUtc().add((after - before) ~/ 2);
        return true;
      } catch (error) {
        developer.log(
          'Time sync attempt $attempt/$maxRetries failed',
          name: 'TimeSyncService',
          error: error,
          level: 900,
        );
        if (attempt < maxRetries) {
          await Future<void>.delayed(Duration(seconds: attempt));
        }
      }
    }
    return false;
  }
}
