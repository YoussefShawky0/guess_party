import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Keeps the player alive while the waiting room is open and owns the one way
/// out of it: the system back button and the header both call `leave`.
class RoomLifecycleManager extends StatefulWidget {
  final String roomId;

  /// Null until the player shows up in the roster.
  final String? playerId;
  final bool isHost;

  /// Shared-Device rooms send no heartbeat.
  final bool isOnlineMode;
  final Widget Function(BuildContext context, VoidCallback leave) builder;

  /// Called once, as soon as the player chooses to leave.
  final VoidCallback onLeaving;

  const RoomLifecycleManager({
    super.key,
    required this.roomId,
    required this.playerId,
    required this.isHost,
    required this.isOnlineMode,
    required this.builder,
    required this.onLeaving,
  });

  @override
  State<RoomLifecycleManager> createState() => _RoomLifecycleManagerState();
}

class _RoomLifecycleManagerState extends State<RoomLifecycleManager>
    with WidgetsBindingObserver {
  static const _heartbeatInterval = Duration(seconds: 25);
  static const _inFlightWait = Duration(seconds: 2);

  // A host leaves the app for minutes to share the code and must keep the
  // room, so only players silent for 5 minutes count as gone.
  static const _cleanupInterval = Duration(minutes: 1);
  static const _staleSeconds = 300;

  final _inFlight = <Future<void>>{};
  Timer? _heartbeatTimer;
  Timer? _cleanupTimer;
  bool _inBackground = false;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _inBackground = _isBackground(WidgetsBinding.instance.lifecycleState);
    _restartHeartbeat();
  }

  @override
  void didUpdateWidget(RoomLifecycleManager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playerId != oldWidget.playerId ||
        widget.isOnlineMode != oldWidget.isOnlineMode) {
      _restartHeartbeat();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stopHeartbeat();
    super.dispose();
  }

  // `inactive` is only a pause between screens (a dialog, the app switcher),
  // so it is neither background nor foreground news.
  static bool _isBackground(AppLifecycleState? state) =>
      state == AppLifecycleState.hidden ||
      state == AppLifecycleState.paused ||
      state == AppLifecycleState.detached;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    Sentry.addBreadcrumb(
      Breadcrumb(
        category: 'lifecycle',
        message: 'app lifecycle: $state',
        level: SentryLevel.info,
        data: {'roomId': widget.roomId},
      ),
    );
    if (state == AppLifecycleState.inactive) return;
    // Going to the background must never report offline: a host leaves the
    // app to share the room code and would lose the host role.
    _inBackground = _isBackground(state);
    _restartHeartbeat();
  }

  /// Stops the timer, then starts it again with one write when a heartbeat is
  /// due. Never leaves more than one timer behind.
  void _restartHeartbeat() {
    _stopHeartbeat();
    if (_leaving ||
        _inBackground ||
        !widget.isOnlineMode ||
        widget.playerId == null) {
      return;
    }
    _sendHeartbeat();
    _heartbeatTimer = Timer.periodic(
      _heartbeatInterval,
      (_) => _sendHeartbeat(),
    );
    _cleanupTimer = Timer.periodic(_cleanupInterval, (_) => _cleanStale());
  }

  void _stopHeartbeat() {
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    _cleanupTimer?.cancel();
    _cleanupTimer = null;
  }

  Future<void> _cleanStale() async {
    if (_leaving) return;
    try {
      await context.read<RoomCubit>().markStalePlayersOffline(
        roomId: widget.roomId,
        staleSeconds: _staleSeconds,
      );
    } catch (_) {
      // Best effort: the next minute tries again.
    }
  }

  void _sendHeartbeat() {
    final playerId = widget.playerId;
    if (playerId == null || _leaving) return;
    final write = _write(context.read<RoomCubit>(), playerId);
    _inFlight.add(write);
    write.whenComplete(() => _inFlight.remove(write));
  }

  Future<void> _write(RoomCubit cubit, String playerId) async {
    try {
      await cubit.setPlayerStatus(playerId: playerId, isOnline: true);
    } catch (_) {
      // Best effort: the next tick tries again.
    }
  }

  void _leave() {
    if (_leaving) return;
    _leaving = true;
    widget.onLeaving();
    _finishLeaving();
  }

  Future<void> _finishLeaving() async {
    _stopHeartbeat();
    final cubit = context.read<RoomCubit>();
    final playerId = widget.playerId;
    final roomId = widget.roomId;
    final isHost = widget.isHost;
    try {
      if (playerId != null) {
        // A heartbeat that lands after the leave would bring the player back.
        final pending = Future.wait(_inFlight.toList());
        Future<void> leaveRoom() => cubit.leaveRoomSession(
          playerId: playerId,
          roomId: roomId,
          isHost: isHost,
        );
        var stillPending = false;
        await pending.timeout(
          _inFlightWait,
          onTimeout: () {
            stillPending = true;
            return const [];
          },
        );
        if (stillPending) {
          // Too slow to wait for: leave again once it has landed.
          unawaited(pending.then((_) => leaveRoom()).catchError((_) {}));
        }
        await leaveRoom();
      }
    } catch (_) {
      // The player still goes home; the server closes the seat when it
      // stops hearing from them.
    }
    if (mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _leave();
      },
      child: widget.builder(context, _leave),
    );
  }
}
