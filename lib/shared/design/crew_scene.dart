import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/presentation/game_feedback.dart';

import 'crew_scene_art.dart';
import 'crew_scene_lamp.dart';

const _imposterPoses = ['calm', 'watched', 'panic', 'hide'];

/// The Home picture: the crew round a table, everyone holding a word card,
/// the red imposter holding a "?" and pretending to know.
///
/// Calm by default: every 7 to 10 seconds one short act (the lamp goes out and
/// all stare, the crew glance, the imposter ducks), the rest of the time it is
/// still. The first act comes after 4 seconds. A tap on a
/// character is extra fun, not a feature, so the characters are hidden from
/// screen readers and the whole scene is labelled with the title.
///
/// The drawing is the same in both directions; only [trailing] follows the
/// text direction. The scene draws behind the status bar: pass its height as
/// [topInset]. Pictures come from `tool/art`.
class CrewScene extends StatefulWidget {
  const CrewScene({
    super.key,
    this.trailing,
    this.topInset = 0,
    this.maxHeight,
  });

  /// Sits in the top end corner, under the status bar (Home's settings).
  final Widget? trailing;

  /// Height of the status bar: the scene grows by this much at the top.
  final double topInset;

  /// Optional height cap including [topInset]. The backdrop still fills the width.
  final double? maxHeight;

  @override
  State<CrewScene> createState() => _CrewSceneState();
}

class _CrewSceneState extends State<CrewScene>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const _acts = [2, 1, 3];
  static const _firstWait = Duration(seconds: 4);
  // The faces turn to the stare at this point of the lamp act, in full dark.
  static const _lampStare = Duration(milliseconds: 1000);
  static const _actLength = {
    1: Duration(milliseconds: 900),
    2: Duration(milliseconds: 900),
    3: Duration(milliseconds: 1300),
  };
  static const _glide = Duration(milliseconds: 160);
  static const _hopLength = Duration(milliseconds: 350);
  static const _duckLength = Duration(milliseconds: 1300);
  static const _hopHeight = 14.0;
  static const _idleTimeout = Duration(seconds: 60);

  final _random = math.Random();

  /// How far the imposter has ducked, and how far its card is tilted: 0..1.
  late final _hide = AnimationController(vsync: this, duration: _glide);
  late final _tilt = AnimationController(vsync: this, duration: _glide);
  late final _hop = AnimationController(vsync: this, duration: _hopLength);

  /// The lamp act, 0..1 over [lampLength]. At rest it is 0, which is full light.
  late final _lamp = AnimationController(vsync: this, duration: lampLength);

  Timer? _actTimer;
  Timer? _idleTimer;
  Timer? _duckTimer;
  final _shockTimers = <CrewMember, Timer>{};

  int _act = 0;
  int _nextAct = 0;
  bool _duck = false;
  CrewMember? _hopper;
  final _shocked = <CrewMember>{};

  bool _reduceMotion = false;
  bool _tickers = true;
  bool _resumed = true;
  bool _idle = false;
  bool _precached = false;
  bool _firstAct = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _resumed = lifecycle == null || lifecycle == AppLifecycleState.resumed;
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
    _actTimer?.cancel();
    _idleTimer?.cancel();
    _duckTimer?.cancel();
    for (final timer in _shockTimers.values) {
      timer.cancel();
    }
    _hide.dispose();
    _tilt.dispose();
    _hop.dispose();
    _lamp.dispose();
    super.dispose();
  }

  // ── The acts ─────────────────────────────────────────────────────────────

  bool get _mayAct => !_reduceMotion && _tickers && _resumed && !_idle;

  /// May put the scene back to calm, so outside a build it needs a setState.
  void _sync() {
    if (_mayAct) {
      _idleTimer ??= Timer(_idleTimeout, _onIdle);
      if (_actTimer == null) _scheduleAct();
    } else {
      _idleTimer?.cancel();
      _idleTimer = null;
      _actTimer?.cancel();
      _actTimer = null;
      if (_lamp.isAnimating || _lamp.value != 0) _lamp.value = 0;
      if (_act != 0) {
        _act = 0;
        _move();
      }
    }
  }

  void _scheduleAct() {
    final wait = _firstAct
        ? _firstWait
        : Duration(milliseconds: 7000 + _random.nextInt(3001));
    _firstAct = false;
    _actTimer = Timer(wait, () {
      final act = _acts[_nextAct++ % _acts.length];
      if (act == 2) {
        _playLamp();
      } else {
        _play(act, _actLength[act]!);
      }
    });
  }

  void _play(int act, Duration length) {
    _act = act;
    _changed();
    _actTimer = Timer(length, () {
      _act = 0;
      _changed();
      _scheduleAct();
    });
  }

  /// The lamp always leads into the stare: calm faces while it flickers, the
  /// stare from full dark, and the stare lasts its 900 ms after the light is back.
  void _playLamp() {
    _lamp.forward(from: 0);
    _actTimer = Timer(_lampStare, () {
      _play(2, lampLength - _lampStare + _actLength[2]!);
    });
  }

  void _onIdle() {
    _idleTimer = null;
    _idle = true;
    setState(_sync);
  }

  void _onPointer(PointerEvent event) {
    if (!_idle) {
      // Any pointer starts the 60 seconds again.
      _idleTimer?.cancel();
      _idleTimer = null;
    }
    _idle = false;
    _sync();
  }

  void _changed() {
    if (!mounted) return;
    setState(_move);
  }

  /// Glides to the pose the state asks for. Not at all with reduced motion.
  void _move() {
    if (_reduceMotion) return;
    _hide.animateTo(_imposterPose == 'hide' ? 1 : 0, curve: Curves.easeInOut);
    _tilt.animateTo(_act == 2 ? 1 : 0, curve: Curves.easeInOut);
  }

  // ── Taps ─────────────────────────────────────────────────────────────────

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

  // ── Poses ────────────────────────────────────────────────────────────────

  String get _imposterPose {
    // Without movement the card cannot rise, so a tap shows the panic face.
    if (_duck) return _reduceMotion ? 'panic' : 'hide';
    return _imposterPoses[_act];
  }

  String _crewPose(CrewMember who) {
    if (_shocked.contains(who)) return 'shock';
    final surprised = who == CrewMember.pear || who == CrewMember.round;
    return switch (_act) {
      0 => 'calm',
      1 => 'look',
      _ => surprised ? 'shock' : 'look',
    };
  }

  // ── Drawing ──────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final title = context.l10n.homeTitle;
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointer,
      onPointerMove: _onPointer,
      child: Stack(
        children: [
          // Gives the height without a LayoutBuilder, so the scene can sit
          // inside an IntrinsicHeight.
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(height: widget.topInset),
              Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: _artWidth(600)),
                  child: const AspectRatio(
                    aspectRatio: crewSceneWidth / crewSceneHeight,
                  ),
                ),
              ),
            ],
          ),
          Positioned.fill(
            child: LayoutBuilder(
              builder: (context, constraints) =>
                  _scene(title, constraints.maxWidth),
            ),
          ),
        ],
      ),
    );
  }

  double _artWidth(double width) {
    final cap = widget.maxHeight;
    final heightWidth = cap == null
        ? width
        : math.max(0.0, cap - widget.topInset) *
              crewSceneWidth /
              crewSceneHeight;
    return math.min(600.0, math.min(width, heightWidth));
  }

  Widget _scene(String title, double width) {
    final scale = _artWidth(width) / crewSceneWidth;
    final dx = (width - crewSceneWidth * scale) / 2;
    final top = widget.topInset;
    final frame = _Frame(scale, dx, top);
    final radius = Radius.circular(34 * scale);

    return ClipRRect(
      borderRadius: BorderRadius.only(bottomLeft: radius, bottomRight: radius),
      child: Stack(
        children: [
          Positioned.fill(
            child: Semantics(
              container: true,
              label: title,
              excludeSemantics: true,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: const CrewSceneBackdropPainter(),
                    ),
                  ),
                  Positioned.fill(
                    child: CustomPaint(
                      painter: CrewSceneLampPainter(
                        lamp: _lamp,
                        scale: scale,
                        dx: dx,
                        top: top,
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: Listenable.merge([_hide, _hop]),
                      builder: (_, _) => _bodies(frame),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: CrewSceneTablePainter(
                          scale: scale,
                          dx: dx,
                          top: top,
                        ),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: Listenable.merge([_hide, _tilt]),
                        builder: (_, _) => _cards(frame),
                      ),
                    ),
                  ),
                  // Darkens the picture but not the title.
                  Positioned.fill(
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: CrewSceneShadePainter(lamp: _lamp),
                      ),
                    ),
                  ),
                  Positioned(
                    left: dx,
                    width: crewSceneWidth * scale,
                    top: top + 316 * scale,
                    child: IgnorePointer(child: _Title(title, scale)),
                  ),
                ],
              ),
            ),
          ),
          if (widget.trailing != null)
            PositionedDirectional(
              top: top + 8,
              end: 12,
              child: widget.trailing!,
            ),
        ],
      ),
    );
  }

  Widget _bodies(_Frame frame) {
    final sink = imposterSink * _hide.value;
    return Stack(
      children: [
        for (final who in crewOrder)
          _character(
            frame,
            key: Key('crew-${who.name}'),
            asset: 'assets/images/crew/${who.name}_${_crewPose(who)}.png',
            spot: crewSpots[who]!,
            lift: _hopper == who
                ? -_hopHeight * math.sin(math.pi * _hop.value)
                : 0,
            onTap: () => _tapCrew(who),
          ),
        _character(
          frame,
          key: const Key('crew-imposter'),
          asset: 'assets/images/crew/imposter_$_imposterPose.png',
          spot: CrewSpot(
            imposterSpot.x,
            imposterSpot.y + sink,
            imposterSpot.scale,
            imposterSpot.tilt,
          ),
          onTap: _tapImposter,
        ),
      ],
    );
  }

  Widget _character(
    _Frame frame, {
    required Key key,
    required String asset,
    required CrewSpot spot,
    required VoidCallback onTap,
    double lift = 0,
  }) {
    return Positioned(
      left: 0,
      top: 0,
      width: crewPictureWidth,
      height: crewPictureHeight,
      child: Transform(
        transform: frame.place(
          spot.x,
          spot.y + lift,
          spot.tilt,
          spot.scale,
          crewFeetX,
          crewFeetY,
        ),
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: _picture(asset, crewPictureWidth, crewPictureHeight),
        ),
      ),
    );
  }

  Widget _cards(_Frame frame) {
    final rise = imposterCardRise * _hide.value;
    final tilt = imposterCardSpot.tilt + imposterStareTilt * _tilt.value;
    return Stack(
      children: [
        for (final who in crewOrder)
          _card(
            frame,
            'card_word',
            crewCards[who]!.x,
            crewCards[who]!.y,
            crewCards[who]!.tilt,
          ),
        _card(
          frame,
          'card_imposter',
          imposterCardSpot.x,
          imposterCardSpot.y - rise,
          tilt,
        ),
      ],
    );
  }

  Widget _card(_Frame frame, String name, double x, double y, double tilt) {
    return Positioned(
      left: 0,
      top: 0,
      width: crewCardSize,
      height: crewCardSize,
      child: Transform(
        transform: frame.place(
          x,
          y,
          tilt,
          1,
          crewCardSize / 2,
          crewCardSize / 2,
        ),
        // The "?" is drawn the Arabic way round.
        child: Transform.flip(
          flipX: Directionality.of(context) == TextDirection.ltr,
          child: _picture(
            'assets/images/crew/$name.png',
            crewCardSize,
            crewCardSize,
          ),
        ),
      ),
    );
  }

  Widget _picture(String asset, double width, double height) => Image.asset(
    asset,
    width: width,
    height: height,
    fit: BoxFit.fill,
    gaplessPlayback: true,
    filterQuality: FilterQuality.medium,
    excludeFromSemantics: true,
  );
}

/// Where the drawing sits on the canvas.
class _Frame {
  const _Frame(this.scale, this.dx, this.top);

  final double scale;
  final double dx;
  final double top;

  /// Puts a picture whose anchor ([ax], [ay]) is at ([x], [y]) of the drawing,
  /// tilted by [degrees] and [size] times bigger.
  Matrix4 place(
    double x,
    double y,
    double degrees,
    double size,
    double ax,
    double ay,
  ) {
    return Matrix4.identity()
      ..translateByDouble(dx + x * scale, top + y * scale, 0, 1)
      ..rotateZ(degrees * math.pi / 180)
      ..scaleByDouble(size * scale, size * scale, 1, 1)
      ..translateByDouble(-ax, -ay, 0, 1);
  }
}

/// The title: white, with an ink outline, one line that shrinks to fit.
class _Title extends StatelessWidget {
  const _Title(this.text, this.scale);

  final String text;
  final double scale;

  @override
  Widget build(BuildContext context) {
    // A ring of sixteen shadows makes the outline in one Text.
    final reach = 4.5 * scale;
    final outline = [
      for (var i = 0; i < 16; i++)
        Shadow(
          color: CrewSceneColors.ink,
          offset: Offset.fromDirection(i * math.pi / 8, reach),
        ),
    ];
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 12 * scale),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          text,
          maxLines: 1,
          // Fixed size: it is already a headline and must stay on the table.
          textScaler: TextScaler.noScaling,
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
            color: Colors.white,
            fontSize: 36 * scale,
            fontWeight: FontWeight.w800,
            height: 1,
            shadows: outline,
          ),
        ),
      ),
    );
  }
}
