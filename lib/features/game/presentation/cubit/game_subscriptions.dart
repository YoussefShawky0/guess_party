import 'dart:async';

import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';

/// The three live streams of the shown game: its round, players and room
/// status. They are always replaced together.
class GameSubscriptions {
  GameSubscriptions(this._repository, this._tracker);

  final GameRepository _repository;
  final GameTracker _tracker;
  StreamSubscription<RoundInfo>? _roundSubscription;
  StreamSubscription<List<Player>>? _playersSubscription;
  StreamSubscription<String>? _roomStatusSubscription;

  int get activeCount =>
      (_roundSubscription == null ? 0 : 1) +
      (_playersSubscription == null ? 0 : 1) +
      (_roomStatusSubscription == null ? 0 : 1);

  /// Incremented every time subscriptions are replaced (or the cubit closes) so
  /// a stale concurrent replacement never assigns or leaks streams.
  int _generation = 0;

  Future<void> replace(
    String roundId, {
    required String roomId,
    required bool Function() isSessionCurrent,
    required void Function(RoundInfo) onRound,
    required void Function(List<Player>) onPlayers,
    required void Function(String) onRoomStatus,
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

    _roundSubscription = _repository.watchRoundUpdates(roundId: roundId).listen(
      (round) {
        if (isCurrent()) onRound(round);
      },
    );
    _playersSubscription = _repository.watchRoomPlayers(roomId: roomId).listen((
      players,
    ) {
      if (isCurrent()) onPlayers(players);
    });
    _roomStatusSubscription = _repository
        .watchRoomStatus(roomId: roomId)
        .listen((status) {
          if (isCurrent()) onRoomStatus(status);
        });
  }

  /// Nothing is delivered from the moment this is called.
  Future<void> cancel() async {
    _generation++;
    await _roundSubscription?.cancel();
    await _playersSubscription?.cancel();
    await _roomStatusSubscription?.cancel();
    _roundSubscription = null;
    _playersSubscription = null;
    _roomStatusSubscription = null;
  }
}
