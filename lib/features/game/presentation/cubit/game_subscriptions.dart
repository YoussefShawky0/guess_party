import 'dart:async';

import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';

enum _Feed { round, players, room }

/// The three live streams of the shown game: its round, players and room
/// status. They are always replaced together.
class GameSubscriptions {
  GameSubscriptions(this._repository, this._tracker);

  final GameRepository _repository;
  final GameTracker _tracker;
  StreamSubscription<RoundInfo>? _roundSubscription;
  StreamSubscription<List<Player>>? _playersSubscription;
  StreamSubscription<String>? _roomStatusSubscription;

  final _broken = <_Feed>{};
  Timer? _pollTimer;
  bool _foreground = true;
  bool _resubscribe = false;
  bool _reading = false;
  Future<void> Function(bool resubscribe)? _onRecover;

  bool get isRecovering => _broken.isNotEmpty;

  int get activeCount =>
      (_roundSubscription == null ? 0 : 1) +
      (_playersSubscription == null ? 0 : 1) +
      (_roomStatusSubscription == null ? 0 : 1);

  /// Incremented every time subscriptions are replaced (or the cubit closes) so
  /// a stale concurrent replacement never assigns or leaks streams.
  int _generation = 0;

  Future<void> replace(
    String? roundId, {
    required String roomId,
    required bool Function() isSessionCurrent,
    required void Function(RoundInfo) onRound,
    required void Function(List<Player>) onPlayers,
    required void Function(String) onRoomStatus,
    void Function(bool)? onConnectionChanged,
    Future<void> Function(bool resubscribe)? onRecover,
  }) async {
    _tracker.addBreadcrumb(
      'subscribeToGameUpdates',
      data: {'roundId': roundId},
    );
    final generation = ++_generation;
    final previous = <StreamSubscription<Object?>?>[
      _roundSubscription,
      _playersSubscription,
      _roomStatusSubscription,
    ];
    _roundSubscription = null;
    _playersSubscription = null;
    _roomStatusSubscription = null;
    await Future.wait<void>([
      for (final subscription in previous)
        if (subscription != null) subscription.cancel(),
    ]);
    // A newer replacement (or close) superseded this one while cancelling.
    bool isCurrent() => generation == _generation && isSessionCurrent();
    if (!isCurrent()) return;

    _onRecover = onRecover;

    void restored(_Feed feed) {
      if (_broken.remove(feed) && _broken.isEmpty) {
        _resubscribe = false;
        onConnectionChanged?.call(false);
      }
    }

    StreamSubscription<T> listen<T>(
      Stream<T> stream,
      _Feed feed,
      void Function(T) onEvent,
    ) {
      void interrupted() {
        if (!isCurrent() || onRecover == null) return;
        final wasHealthy = _broken.isEmpty;
        _broken.add(feed);
        _resubscribe = true;
        if (wasHealthy) onConnectionChanged?.call(true);
        _scheduleRecovery();
      }

      return stream.listen(
        (value) {
          if (!isCurrent()) return;
          restored(feed);
          onEvent(value);
        },
        onError: (Object _, StackTrace __) => interrupted(),
        onDone: interrupted,
      );
    }

    if (roundId != null) {
      _roundSubscription = listen(
        _repository.watchRoundUpdates(roundId: roundId),
        _Feed.round,
        onRound,
      );
    } else {
      restored(_Feed.round);
    }
    _playersSubscription = listen(
      _repository.watchRoomPlayers(roomId: roomId),
      _Feed.players,
      onPlayers,
    );
    _roomStatusSubscription = listen(
      _repository.watchRoomStatus(roomId: roomId),
      _Feed.room,
      onRoomStatus,
    );
  }

  void setForeground(bool foreground) {
    _foreground = foreground;
    if (foreground) {
      // Resume already asks for a snapshot.
      _scheduleRecovery(immediate: false);
    } else {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  void _scheduleRecovery({bool immediate = true}) {
    if (!_foreground || _broken.isEmpty || _pollTimer != null) return;
    _pollTimer = Timer(const Duration(seconds: 15), () {
      _pollTimer = null;
      _scheduleRecovery();
    });
    if (immediate) unawaited(_recover());
  }

  Future<void> _recover() async {
    final recover = _onRecover;
    if (_reading || recover == null) return;
    _reading = true;
    final resubscribe = _resubscribe;
    _resubscribe = false;
    try {
      await recover(resubscribe);
    } finally {
      _reading = false;
    }
  }

  /// Nothing is delivered from the moment this is called.
  Future<void> cancel() async {
    _generation++;
    _pollTimer?.cancel();
    _pollTimer = null;
    _broken.clear();
    _onRecover = null;
    _resubscribe = false;
    final round = _roundSubscription;
    final players = _playersSubscription;
    final room = _roomStatusSubscription;
    _roundSubscription = null;
    _playersSubscription = null;
    _roomStatusSubscription = null;
    await round?.cancel();
    await players?.cancel();
    await room?.cancel();
  }
}
