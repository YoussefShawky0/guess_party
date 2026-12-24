import 'dart:async';

import 'package:flutter/widgets.dart';

/// One endless, repeating animation for a decorative backdrop.
///
/// Give [builder] the animation to a `CustomPainter` as `repaint:`, so nothing
/// rebuilds per frame. The loop is a single still frame when the platform asks
/// to reduce animations. It stops while the ticker mode is off, while the app
/// is not resumed, and after [idleTimeout] without pointer input inside it.
/// Any pointer resumes it.
class AmbientLoop extends StatefulWidget {
  const AmbientLoop({
    super.key,
    required this.duration,
    required this.builder,
    this.idleTimeout = const Duration(seconds: 60),
    this.initialValue = 0,
  });

  final Duration duration;
  final Duration idleTimeout;

  /// Where the loop is when it starts and in the still frame, 0..1.
  final double initialValue;
  final Widget Function(BuildContext context, Animation<double> animation)
  builder;

  @override
  State<AmbientLoop> createState() => _AmbientLoopState();
}

class _AmbientLoopState extends State<AmbientLoop>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: widget.duration,
    value: widget.initialValue,
  );

  Timer? _idleTimer;
  bool _reduceMotion = false;
  bool _resumed = true;
  bool _idle = false;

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
    _sync();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _resumed = state == AppLifecycleState.resumed;
    _sync();
  }

  bool get _shouldRun => !_reduceMotion && !_idle && _resumed;

  void _sync() {
    if (_shouldRun) {
      if (!_controller.isAnimating) _controller.repeat();
      _idleTimer ??= Timer(widget.idleTimeout, _onIdle);
    } else {
      if (_controller.isAnimating) _controller.stop();
      _idleTimer?.cancel();
      _idleTimer = null;
    }
  }

  void _onIdle() {
    _idleTimer = null;
    _idle = true;
    _sync();
  }

  void _onPointer(PointerEvent event) {
    _idleTimer?.cancel();
    _idleTimer = null;
    _idle = false;
    _sync();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _idleTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: _onPointer,
      onPointerMove: _onPointer,
      child: widget.builder(context, _controller),
    );
  }
}
