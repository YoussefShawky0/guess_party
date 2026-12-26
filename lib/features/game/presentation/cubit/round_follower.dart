import 'dart:async';

import 'package:guess_party/features/game/presentation/cubit/game_retry_scheduler.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';

/// Decides when to check whether the server has moved past the shown round.
/// The check itself is given as `tryFollow`.
class RoundFollower {
  RoundFollower({
    required bool Function() canFollow,
    required bool Function() isClosed,
    required Future<bool> Function() tryFollow,
    required GameRetryScheduler retryScheduler,
    required List<Duration> retryDelays,
    required GameTracker tracker,
  }) : _canFollow = canFollow,
       _isClosed = isClosed,
       _tryFollow = tryFollow,
       _retryScheduler = retryScheduler,
       _retryDelays = retryDelays,
       _tracker = tracker;

  final bool Function() _canFollow;
  final bool Function() _isClosed;
  final Future<bool> Function() _tryFollow;
  final GameRetryScheduler _retryScheduler;
  final List<Duration> _retryDelays;
  final GameTracker _tracker;

  bool _running = false;
  bool _again = false;
  bool _skippedWhileCreating = false;

  /// `rooms` also changes when the host starts a new round, so every
  /// non-final status event makes an online guest check whether the server
  /// has moved past its round. One check runs at a time; events arriving
  /// meanwhile cause exactly one more.
  void request() {
    if (!_canFollow()) return;
    if (_running) {
      _again = true;
      return;
    }
    _running = true;
    unawaited(_run());
  }

  bool deferWhileCreating(bool isCreatingRound) {
    if (!isCreatingRound) return false;
    _skippedWhileCreating = true;
    return true;
  }

  void roundCreationFinished() {
    // A room event skipped during creation is checked now; after a success
    // it finds the same round and stops without loading.
    if (_skippedWhileCreating) {
      _skippedWhileCreating = false;
      request();
    }
  }

  Future<void> _run() async {
    try {
      do {
        _again = false;
        await _follow();
      } while (_again && !_isClosed());
    } finally {
      _running = false;
    }
  }

  Future<void> _follow() async {
    for (var attempt = 0; ; attempt++) {
      if (await _tryFollow()) return;
      if (attempt >= _retryDelays.length) {
        _tracker.addBreadcrumb(
          'followRound:gaveUp',
          data: {'attempts': attempt + 1},
        );
        return;
      }
      await _retryScheduler.wait(_retryDelays[attempt]);
    }
  }
}
