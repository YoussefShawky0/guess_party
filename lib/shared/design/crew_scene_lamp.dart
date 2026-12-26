import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// The lamp act: it trembles, goes out for a moment and comes back.
const lampLength = Duration(milliseconds: 1800);

/// Putting the lamp out, and the flicker when it is put back on.
const lampOffLength = Duration(milliseconds: 240);
const lampOnLength = Duration(milliseconds: 600);

/// Darkest the picture gets during the act, with [lampShade] at 1.
const lampShadeOpacity = .62;

/// How dark the picture is while the player keeps the lamp out.
const lampNightOpacity = .8;

typedef _Points = List<(double, double)>;

// (milliseconds, value) pairs.
const _lightPoints = <(double, double)>[
  (0, 1),
  (150, .70),
  (300, 1),
  (475, .45),
  (650, .85),
  (850, 0),
  (1200, 0),
  (1320, .25),
  (1450, 0),
  (1800, 1),
];

const _shadePoints = <(double, double)>[
  (0, 0),
  (650, 0),
  (850, 1),
  (1450, 1),
  (1800, 0),
];

// (share of [lampOnLength], light) pairs: two dips in 600 ms, then steady.
const _flickerPoints = <(double, double)>[
  (0, 0),
  (.12, .7),
  (.22, .1),
  (.38, .85),
  (.48, .3),
  (.65, 1),
  (1, 1),
];

double _along(_Points points, double ms) {
  for (var i = 1; i < points.length; i++) {
    final (end, to) = points[i];
    if (ms <= end) {
      final (start, from) = points[i - 1];
      final u = (ms - start) / (end - start);
      return from + (to - from) * Curves.easeInOut.transform(u);
    }
  }
  return points.last.$2;
}

double _alongAct(_Points points, double t) =>
    _along(points, t.clamp(0.0, 1.0) * lampLength.inMilliseconds);

/// Light of the bulb and cone at [t] (0..1 along the act): 1 is full light.
double lampLight(double t) => _alongAct(_lightPoints, t);

/// How dark the whole picture is at [t]. It dims once and does not follow the
/// small tremble of [lampLight], so nothing flashes (WCAG 2.3.1).
double lampShade(double t) => _alongAct(_shadePoints, t);

/// Light of the bulb at [t] (0..1) while the lamp is being put back on.
double lampFlicker(double t) => _along(_flickerPoints, t.clamp(0.0, 1.0));

/// Swing of the lamp in degrees at [t]: small, damped, 0 at both ends.
double lampSwing(double t) {
  final u = t.clamp(0.0, 1.0);
  return 2 * (1 - u) * (1 - u) * math.sin(7 * math.pi * u);
}

/// Everything that decides how lit the room is: the automatic act and the
/// player's switch. Both are plain animations, so no timer can outlive them.
///
/// The switch is [isOn]; the picture follows it. A tap during the act ends the
/// act at once and wins, and any number of quick taps ends in the state of the
/// last one.
class CrewLamp {
  CrewLamp(TickerProvider vsync, {bool initiallyOn = true})
    : _on = initiallyOn,
      _startup = !initiallyOn,
      act = AnimationController(vsync: vsync, duration: lampLength),
      _power = AnimationController(
        vsync: vsync,
        duration: lampOnLength,
        value: initiallyOn ? 1 : 0,
      );

  /// The automatic act, 0..1 over [lampLength]. At rest it is 0: full light.
  final AnimationController act;

  /// 1 with the lamp on, 0 with it out; between them while it changes.
  final AnimationController _power;

  bool _on;
  bool _startup;

  bool get isOn => _on;

  Listenable get changes => Listenable.merge([act, _power]);

  /// [night] as an animation, for fades: the bright eyes and the dimmed title.
  late final Animation<double> nightAnimation = ReverseAnimation(_power);
  Animation<double> get powerAnimation => _power.view;

  /// How dark the picture is because of the switch: 0 lit, 1 out.
  double get night => 1 - _power.value;

  bool get hasStartupShade => _startup && night > 0;

  /// Light of the bulb and cone, 0..1.
  double get light {
    final switched = _power.status == AnimationStatus.forward
        ? lampFlicker(_power.value)
        : _power.value;
    return math.min(lampLight(act.value), switched);
  }

  /// Opacity of the navy layer: the act dims it once, the switch holds it.
  double get shade => math.max(
    lampShadeOpacity * lampShade(act.value),
    (hasStartupShade ? 1 : lampNightOpacity) * night,
  );

  void turnOn({required bool animate}) {
    if (!_on) _setPower(true, animate: animate);
  }

  /// Flips the switch. Without [animate] it is done on the spot.
  void toggle({required bool animate}) {
    _startup = false;
    _setPower(!_on, animate: animate);
  }

  void _setPower(bool on, {required bool animate}) {
    _on = on;
    // The act ends here. If it had already darkened the room, the switch
    // carries on from that dark instead of jumping to light first.
    final dimmed = lampShade(act.value);
    act.value = 0;
    if (!_on && dimmed > 0) _power.value = math.min(_power.value, 1 - dimmed);
    final target = _on ? 1.0 : 0.0;
    if (!animate) {
      _power.value = target;
    } else if (_on) {
      _power.animateTo(1, duration: lampOnLength, curve: Curves.linear);
    } else {
      _power.animateTo(0, duration: lampOffLength, curve: Curves.easeOut);
    }
  }

  /// Ends any movement in the state the switch asks for.
  void settle() {
    act.value = 0;
    _power.value = _on ? 1 : 0;
  }

  void dispose() {
    act.dispose();
    _power.dispose();
  }
}
