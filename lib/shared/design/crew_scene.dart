import 'dart:async';

import 'package:flutter/material.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/presentation/game_feedback.dart';

import 'crew_scene_acts.dart';
import 'crew_scene_art.dart';
import 'crew_scene_bodies.dart';
import 'crew_scene_frame.dart';
import 'crew_scene_lamp.dart';
import 'crew_scene_layers.dart';

/// The Home picture: the crew round a table, everyone holding a word card,
/// the red imposter holding a "?" and pretending to know. A tap on the lamp
/// puts the light out, and the room stays dark, with only the eyes bright,
/// until the next tap.
///
/// It fills the height it is given: the lamp hangs from the top, the table is
/// low, and the dark blue of the table runs on under [footer], which sits at
/// the bottom (Home's buttons) and may be any height.
///
/// Calm by default: now and then one short act (see `CrewActs`), and none
/// while the lamp is out. A tap on a character is extra fun, not a feature, so
/// the characters are hidden from screen readers and the whole scene is
/// labelled with the title.
///
/// The drawing is the same in both directions; only [trailing] follows the
/// text direction. The scene draws behind the status bar: pass its height as
/// [topInset]. Pictures come from `tool/art`.
class CrewScene extends StatefulWidget {
  const CrewScene({
    super.key,
    this.trailing,
    this.footer,
    this.topInset = 0,
    this.ready = true,
  });

  /// Sits in the top end corner, under the status bar (Home's settings).
  final Widget? trailing;

  /// Sits at the bottom, over the table.
  final Widget? footer;

  /// Height of the status bar.
  final double topInset;

  /// Starts in darkness if false. The first true value lights the room.
  final bool ready;

  @override
  State<CrewScene> createState() => _CrewSceneState();
}

class _CrewSceneState extends State<CrewScene>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _glide = Duration(milliseconds: 160);
  static const _hopLength = Duration(milliseconds: 350);
  static const _duckLength = Duration(milliseconds: 1300);

  /// How far the imposter has ducked, and how far its card is tilted: 0..1.
  late final _hide = AnimationController(vsync: this, duration: _glide);
  late final _tilt = AnimationController(vsync: this, duration: _glide);
  late final _hop = AnimationController(vsync: this, duration: _hopLength);
  late final _lamp = CrewLamp(this, initiallyOn: _hasLit);
  late final _acts = CrewActs(lamp: _lamp, onChanged: _actChanged);

  Timer? _duckTimer;
  final _shockTimers = <CrewMember, Timer>{};

  bool _duck = false;
  CrewMember? _hopper;
  final _shocked = <CrewMember>{};

  bool _reduceMotion = false;
  bool _tickers = true;
  bool _resumed = true;
  bool _precached = false;
  late bool _hasLit;
  bool _revealWithLamp = false;

  int get _act => _acts.act;

  @override
  void initState() {
    super.initState();
    _hasLit = widget.ready;
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _resumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
  }

  @override
  void didUpdateWidget(CrewScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.ready && !_hasLit) {
      _revealWithLamp = true;
      _lamp.turnOn(animate: !_reduceMotion && _shown);
      _hasLit = true;
      _sync();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    _tickers = TickerMode.valuesOf(context).enabled;
    if (!_precached) {
      _precached = true;
      for (final asset in crewSceneAssets) {
        unawaited(precacheImage(AssetImage(asset), context));
      }
    }
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    setState(_sync);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelTimers();
    _hide.dispose();
    _tilt.dispose();
    _hop.dispose();
    _lamp.dispose();
    super.dispose();
  }

  void _cancelTimers() {
    _acts.cancel();
    _duckTimer?.cancel();
    _duckTimer = null;
    for (final timer in _shockTimers.values) {
      timer.cancel();
    }
    _shockTimers.clear();
  }

  // ── The acts ─────────────────────────────────────────────────────────────

  bool get _shown => _tickers && _resumed;

  /// May put the scene back to calm, so outside a build it needs a setState.
  /// No act while the lamp is out: the room is asleep.
  void _sync() {
    if (_reduceMotion && _revealWithLamp) _lamp.settle();
    final cut = _acts.update(
      allowed: widget.ready && !_reduceMotion && _shown && _lamp.isOn,
    );
    if (!_shown) {
      // Off screen or in the background: no timer at all, no half-made move.
      _cancelTimers();
      _lamp.settle();
      _duck = false;
      _hide.value = 0;
      _tilt.value = 0;
      _hop.value = 0;
      _hopper = null;
      _shocked.clear();
    }
    if (cut) _move();
  }

  void _actChanged() {
    if (!mounted) return;
    setState(_move);
  }

  void _onPointer(PointerEvent event) => _acts.touch();

  /// Glides to the pose the state asks for. Not at all with reduced motion.
  void _move() {
    if (_reduceMotion) return;
    _hide.animateTo(
      _mood.imposterPose == 'hide' ? 1 : 0,
      curve: Curves.easeInOut,
    );
    _tilt.animateTo(_act == 2 ? 1 : 0, curve: Curves.easeInOut);
  }

  // ── Taps ─────────────────────────────────────────────────────────────────

  /// The player's tap wins over the act: the act ends on the spot.
  void _toggleLamp() {
    unawaited(gameFeedbackOf(context).tapHaptic());
    // The lamp reads how dark the act had made the room before the act ends.
    _lamp.toggle(animate: !_reduceMotion);
    _acts.stop();
    setState(() {
      _revealWithLamp = false;
      _sync();
      _move();
    });
  }

  void _tapCrew(CrewMember who) {
    unawaited(gameFeedbackOf(context).tapHaptic());
    _shockTimers[who]?.cancel();
    setState(() => _shocked.add(who));
    if (!_reduceMotion) {
      _hopper = who;
      _hop.forward(from: 0);
    }
    _shockTimers[who] = Timer(_hopLength, () {
      if (!mounted) return;
      setState(() => _shocked.remove(who));
    });
  }

  void _tapImposter() {
    unawaited(gameFeedbackOf(context).tapHaptic());
    _duckTimer?.cancel();
    setState(() => _duck = true);
    _move();
    _duckTimer = Timer(_duckLength, () {
      if (!mounted) return;
      setState(() => _duck = false);
      _move();
    });
  }

  CrewMood get _mood => CrewMood.of(
    act: _act,
    shocked: _shocked,
    duck: _duck,
    reduceMotion: _reduceMotion,
    hopper: _hopper,
  );

  // ── Drawing ──────────────────────────────────────────────────────────────

  Widget _controls(Widget child) => Visibility(
    visible: widget.ready,
    maintainState: true,
    maintainAnimation: true,
    maintainSize: true,
    child: FadeTransition(
      opacity: _revealWithLamp
          ? _lamp.powerAnimation
          : const AlwaysStoppedAnimation(1.0),
      child: child,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final title = context.l10n.homeTitle;
    final footer = widget.footer;
    final trailing = widget.trailing;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointer,
      onPointerMove: _onPointer,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Stack(
              children: [
                // Gives the least height without a LayoutBuilder, so the scene
                // can sit inside an IntrinsicHeight or a sliver that fills.
                SizedBox(
                  width: double.infinity,
                  height: CrewFrame.minHeight(widget.topInset),
                ),
                Positioned.fill(
                  child: LayoutBuilder(
                    builder: (context, constraints) => CrewSceneLayers(
                      frame: CrewFrame.fit(
                        constraints.biggest,
                        widget.topInset,
                      ),
                      lamp: _lamp,
                      title: title,
                      mood: _mood,
                      hide: _hide,
                      hop: _hop,
                      tilt: _tilt,
                      onTapCrew: widget.ready ? _tapCrew : null,
                      onTapImposter: widget.ready ? _tapImposter : null,
                      onToggleLamp: widget.ready ? _toggleLamp : null,
                      trailing: trailing == null ? null : _controls(trailing),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (footer != null)
            CrewSceneFooter(lamp: _lamp, child: _controls(footer)),
        ],
      ),
    );
  }
}
