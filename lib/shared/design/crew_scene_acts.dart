import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'crew_scene_lamp.dart';

/// The automatic acts of the crew: 4 seconds after the start and then every 7
/// to 10 seconds one short act, in turn the lamp and the stare (act 2), the
/// glance (1) and the duck (3). It rests for good after 60 seconds without a
/// pointer, and whenever the owner says it may not act.
///
/// All of it runs on timers owned here, so [cancel] stops everything.
class CrewActs {
  CrewActs({required this.lamp, required this.onChanged});

  static const _order = [2, 1, 3];
  static const _firstWait = Duration(seconds: 4);
  // The faces turn to the stare at this point of the lamp act, in full dark.
  static const _lampStare = Duration(milliseconds: 1000);
  static const _lengths = {
    1: Duration(milliseconds: 900),
    2: Duration(milliseconds: 900),
    3: Duration(milliseconds: 1300),
  };
  static const _idleTimeout = Duration(seconds: 60);

  final CrewLamp lamp;

  /// Called after [act] changed, outside a build.
  final VoidCallback onChanged;
  final _random = math.Random();

  /// 0 for none, else the act that is playing.
  int act = 0;

  Timer? _actTimer;
  Timer? _idleTimer;
  int _next = 0;
  bool _allowed = false;
  bool _idle = false;
  bool _first = true;

  /// Starts or stops the acts. True if one that was playing was cut short.
  bool update({required bool allowed}) {
    _allowed = allowed;
    return _apply();
  }

  /// Any pointer wakes it up and starts the 60 seconds again.
  void touch() {
    _idleTimer?.cancel();
    _idleTimer = null;
    _idle = false;
    _apply();
  }

  /// Ends the act on the spot, for a tap on the lamp.
  void stop() {
    _actTimer?.cancel();
    _actTimer = null;
    act = 0;
    lamp.act.value = 0;
  }

  void cancel() {
    _actTimer?.cancel();
    _idleTimer?.cancel();
    _actTimer = _idleTimer = null;
  }

  bool _apply() {
    if (_allowed && !_idle) {
      _idleTimer ??= Timer(_idleTimeout, _onIdle);
      if (_actTimer == null) _schedule();
      return false;
    }
    cancel();
    lamp.act.value = 0;
    final cut = act != 0;
    act = 0;
    return cut;
  }

  void _onIdle() {
    _idleTimer = null;
    _idle = true;
    _apply();
    onChanged();
  }

  void _schedule() {
    final wait = _first
        ? _firstWait
        : Duration(milliseconds: 7000 + _random.nextInt(3001));
    _first = false;
    _actTimer = Timer(wait, () {
      final next = _order[_next++ % _order.length];
      if (next == 2) {
        _playLamp();
      } else {
        _play(next, _lengths[next]!);
      }
    });
  }

  void _play(int which, Duration length) {
    act = which;
    onChanged();
    _actTimer = Timer(length, () {
      act = 0;
      onChanged();
      _schedule();
    });
  }

  /// The lamp always leads into the stare: calm faces while it flickers, the
  /// stare from full dark, and the stare lasts its 900 ms after the light is
  /// back.
  void _playLamp() {
    lamp.act.forward(from: 0);
    _actTimer = Timer(_lampStare, () {
      _play(2, lampLength - _lampStare + _lengths[2]!);
    });
  }
}
