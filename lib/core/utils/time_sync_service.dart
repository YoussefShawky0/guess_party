import 'dart:async';
import 'dart:developer' as developer;

import 'package:guess_party/core/services/server_clock.dart';

class TimeSyncService {
  TimeSyncService(this.clock, {DateTime Function()? wallNow})
    : _wallNow = wallNow ?? DateTime.now;

  final ServerClock clock;
  final DateTime Function() _wallNow;
  static const _tolerance = Duration(seconds: 2);
  final _stopwatch = Stopwatch()..start();

  DateTime? _wallAnchor;
  DateTime? _serverAnchor;
  Duration _elapsedAnchor = Duration.zero;
  Duration _nextJumpSync = Duration.zero;
  Future<bool>? _pendingSync;

  /// False while the wall clock runs ahead of the stopwatch: the phone slept,
  /// or somebody moved its clock. Do not end a phase on [serverTime] then.
  bool get isSettled {
    final anchor = _wallAnchor;
    if (anchor == null) return true;
    final sinceSync = _stopwatch.elapsed - _elapsedAnchor;
    return _wallNow().toUtc().difference(anchor) - sinceSync <= _tolerance;
  }

  DateTime get serverTime {
    final wall = _wallNow().toUtc();
    final server = _serverAnchor;
    if (server == null) return wall;

    final elapsed = _stopwatch.elapsed;
    final sinceSync = elapsed - _elapsedAnchor;
    final wallSince = wall.difference(_wallAnchor!);
    final drift = wallSince - sinceSync;
    if (drift.abs() > _tolerance && elapsed >= _nextJumpSync) {
      _nextJumpSync = elapsed + const Duration(seconds: 15);
      unawaited(syncWithServer());
    }
    // The stopwatch can stand still while the phone sleeps, so a wall clock
    // that is ahead is trusted until the resync lands. A wall clock that is
    // behind was most likely set back by hand: keep the stopwatch.
    return server.add(drift > _tolerance ? wallSince : sinceSync);
  }

  Future<bool> syncWithServer({int maxRetries = 3}) => _pendingSync ??= _sync(
    maxRetries,
  ).whenComplete(() => _pendingSync = null);

  Future<bool> _sync(int maxRetries) async {
    for (var attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        final before = _stopwatch.elapsed;
        final wallBefore = _wallNow().toUtc();
        final server = await clock.getServerTime();
        final after = _stopwatch.elapsed;
        final wallAfter = _wallNow().toUtc();
        final disagreement =
            wallAfter.difference(wallBefore) - (after - before);
        if (disagreement.abs() > _tolerance) {
          developer.log(
            'Time sync sample rejected: clocks disagree',
            name: 'TimeSyncService',
            level: 900,
          );
          continue;
        }
        _wallAnchor = wallAfter;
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
