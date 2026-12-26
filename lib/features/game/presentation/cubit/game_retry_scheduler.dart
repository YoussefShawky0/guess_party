import 'dart:async';

class GameRetryScheduler {
  final _retryTimers = <Timer, Completer<void>>{};
  bool _disposed = false;

  Future<void> wait(Duration delay) {
    if (_disposed) return Future.value();
    final completed = Completer<void>();
    late final Timer timer;
    timer = Timer(delay, () {
      _retryTimers.remove(timer);
      completed.complete();
    });
    _retryTimers[timer] = completed;
    return completed.future;
  }

  void dispose() {
    _disposed = true;
    for (final entry in _retryTimers.entries) {
      entry.key.cancel();
      entry.value.complete();
    }
    _retryTimers.clear();
  }
}
