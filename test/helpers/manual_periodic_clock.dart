import 'dart:async';

/// Controls periodic ticks without sleeping or advancing unrelated timers.
class ManualPeriodicClock {
  final _timers = <_ManualTimer>[];

  int get activeTimers => _timers.where((timer) => timer.isActive).length;

  Future<T> run<T>(Future<T> Function() body) => runZoned(
    body,
    zoneSpecification: ZoneSpecification(
      createPeriodicTimer: (self, parent, zone, duration, callback) {
        final timer = _ManualTimer(zone.bindUnaryCallback(callback));
        _timers.add(timer);
        return timer;
      },
    ),
  );

  void tick() {
    for (final timer in List.of(_timers)) {
      if (timer.isActive) timer.fire();
    }
  }
}

class _ManualTimer implements Timer {
  _ManualTimer(this.callback);
  final void Function(Timer) callback;

  @override
  bool isActive = true;
  @override
  int tick = 0;

  void fire() {
    tick++;
    callback(this);
  }

  @override
  void cancel() => isActive = false;
}
