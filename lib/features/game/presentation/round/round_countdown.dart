import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The one clock of a round screen. Counts down on the server's time, calls
/// [onSecond] once per value and [onTimeUp] once per [phaseEndTime].
///
/// Put exactly one on a screen: a second one would end the phase twice.
class RoundCountdown extends StatefulWidget {
  const RoundCountdown({
    super.key,
    required this.phaseEndTime,
    required this.onTimeUp,
    required this.builder,
    this.onSecond,
  });

  final DateTime phaseEndTime;
  final VoidCallback onTimeUp;
  final ValueChanged<int>? onSecond;
  final Widget Function(BuildContext context, int remainingSeconds) builder;

  @override
  State<RoundCountdown> createState() => _RoundCountdownState();
}

class _RoundCountdownState extends State<RoundCountdown>
    with WidgetsBindingObserver {
  bool _suspended = false;
  Timer? _timer;
  int? _remaining;
  bool _reportedTimeUp = false;
  bool _settling = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // An observer added now misses an earlier switch away from the app.
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _suspended = lifecycle != null && lifecycle != AppLifecycleState.resumed;
    _restart();
  }

  @override
  void didUpdateWidget(RoundCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phaseEndTime != widget.phaseEndTime) _restart();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _timer?.cancel();
    _suspended = state != AppLifecycleState.resumed;
    if (!_suspended) _tick();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  void _restart() {
    _timer?.cancel();
    _remaining = null;
    _reportedTimeUp = false;
    _tick();
  }

  void _tick() {
    if (!mounted || _suspended) return;
    final left = widget.phaseEndTime.difference(
      context.read<GameCubit>().serverNow,
    );
    // Rounded up, so zero means the time is really over.
    final seconds = left > Duration.zero
        ? (left.inMicroseconds / Duration.microsecondsPerSecond).ceil()
        : 0;
    if (seconds != _remaining) {
      setState(() => _remaining = seconds);
      widget.onSecond?.call(seconds);
    }
    if (seconds > 0) {
      _timer = Timer(left - Duration(seconds: seconds - 1), _tick);
    } else if (!_reportedTimeUp && !context.read<GameCubit>().isClockSettled) {
      unawaited(_settleClock());
    } else if (!_reportedTimeUp) {
      // After the frame: this can run while the screen is still being built.
      final endTime = widget.phaseEndTime;
      WidgetsBinding.instance
        ..addPostFrameCallback((_) {
          if (!mounted ||
              _suspended ||
              _reportedTimeUp ||
              widget.phaseEndTime != endTime) {
            return;
          }
          _reportedTimeUp = true;
          widget.onTimeUp();
        })
        ..ensureVisualUpdate();
    }
  }

  /// The phone slept or its clock was moved: ask the server before saying that
  /// the time is up.
  Future<void> _settleClock() async {
    if (_settling) return;
    _settling = true;
    final cubit = context.read<GameCubit>();
    await cubit.settleClock();
    _settling = false;
    if (!mounted || _suspended) return;
    _timer?.cancel();
    if (cubit.isClockSettled) {
      _tick();
    } else {
      _timer = Timer(const Duration(seconds: 2), _tick);
    }
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.timeRemaining(_remaining ?? 0),
    excludeSemantics: true,
    child: widget.builder(context, _remaining ?? 0),
  );
}

/// "4:07", also below one minute ("0:09"), so the text never jumps in width.
String formatRoundTime(int seconds) =>
    '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';

/// The small clock, for screens where time is not the main thing.
class RoundTimerPill extends StatelessWidget {
  const RoundTimerPill({super.key, required this.remainingSeconds});

  final int remainingSeconds;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
    decoration: const ShapeDecoration(
      color: Colors.black26,
      shape: StadiumBorder(),
    ),
    child: Text(
      formatRoundTime(remainingSeconds),
      textDirection: TextDirection.ltr,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontSize: 16,
        color: remainingSeconds <= 10 ? AppColors.rewardGold : Colors.white,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    ),
  );
}
