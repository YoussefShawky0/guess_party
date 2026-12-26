import 'dart:async';

import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';

/// Owns the room and roster streams of one waiting room, plus the polling
/// fallback that covers for them while Realtime is down. It only reports what
/// arrived; what to show is the cubit's call.
class RoomWatcher {
  final RoomRepository _repository;
  final Duration _pollInterval;
  final bool Function() _isClosed;
  final void Function(Room room) _onRoom;
  final void Function(List<Player> players) _onPlayers;
  final void Function() _onRoomStreamError;

  StreamSubscription<Room>? _roomSubscription;
  StreamSubscription<List<Player>>? _playersSubscription;
  Timer? _pollTimer;
  int _generation = 0;
  int _pollRequest = 0;
  int _appliedPoll = 0;
  int _appliedRosterPoll = 0;
  int _roomEvents = 0;
  int _rosterEvents = 0;
  bool _roomStreamHealthy = true;
  bool _playersStreamHealthy = true;

  RoomWatcher({
    required RoomRepository repository,
    required Duration pollInterval,
    required bool Function() isClosed,
    required void Function(Room room) onRoom,
    required void Function(List<Player> players) onPlayers,
    required void Function() onRoomStreamError,
  }) : _repository = repository,
       _pollInterval = pollInterval,
       _isClosed = isClosed,
       _onRoom = onRoom,
       _onPlayers = onPlayers,
       _onRoomStreamError = onRoomStreamError;

  int get activeCount =>
      (_roomSubscription == null ? 0 : 1) +
      (_playersSubscription == null ? 0 : 1);

  /// Starts counting room events now. The returned function says whether the
  /// room stream delivered anything since, so a slower one-off read can give
  /// way to it.
  bool Function() trackRoomEvents() {
    final seen = _roomEvents;
    return () => seen != _roomEvents;
  }

  /// Replaces the streams. A newer [watch] or [cancel] during the await
  /// supersedes this one, which then installs nothing.
  Future<void> watch(String roomId) async {
    final generation = ++_generation;
    await _detach();
    if (_isClosed() || generation != _generation) return;

    _roomStreamHealthy = true;
    _playersStreamHealthy = true;

    _roomSubscription = _repository
        .watchRoomDetails(roomId: roomId)
        .listen(
          (room) {
            _roomEvents++;
            _roomStreamHealthy = true;
            _stopPollIfHealthy();
            _onRoom(room);
          },
          onError: (_) {
            _roomStreamHealthy = false;
            _startPoll(roomId);
            _onRoomStreamError();
          },
        );

    _playersSubscription = _repository
        .watchRoomPlayers(roomId: roomId)
        .listen(
          (players) {
            _rosterEvents++;
            _playersStreamHealthy = true;
            _stopPollIfHealthy();
            _onPlayers(players);
          },
          onError: (_) {
            // The polling fallback preserves the last roster until Realtime recovers.
            _playersStreamHealthy = false;
            _startPoll(roomId);
          },
        );
  }

  Future<void> cancel() {
    _generation++;
    return _detach();
  }

  Future<void> _detach() {
    final room = _roomSubscription;
    final players = _playersSubscription;
    _roomSubscription = null;
    _playersSubscription = null;
    _stopPoll();
    return Future.wait<void>([
      if (room != null) room.cancel(),
      if (players != null) players.cancel(),
    ]);
  }

  /// Polling is only a fallback while Realtime is unavailable.
  void _startPoll(String roomId) {
    if (_isClosed() || _pollTimer?.isActive == true) return;

    _pollTimer = Timer.periodic(_pollInterval, (timer) async {
      if (_isClosed()) return;

      final request = ++_pollRequest;
      final roomEvents = _roomEvents;
      final rosterEvents = _rosterEvents;
      final results = await Future.wait([
        _repository.getRoomDetails(roomId: roomId),
        _repository.getRoomPlayers(roomId: roomId),
      ]);

      if (_isClosed() || !identical(timer, _pollTimer)) return;

      // Each part only gives way to a newer poll that delivered that part,
      // so a failed newer read never hides an older good answer.
      if (roomEvents == _roomEvents && request > _appliedPoll) {
        results[0].fold((_) {}, (room) {
          _appliedPoll = request;
          _onRoom(room as Room);
        });
      }
      if (rosterEvents == _rosterEvents && request > _appliedRosterPoll) {
        results[1].fold((_) {}, (players) {
          _appliedRosterPoll = request;
          _onPlayers(players as List<Player>);
        });
      }
    });
  }

  void _stopPollIfHealthy() {
    if (_roomStreamHealthy && _playersStreamHealthy) _stopPoll();
  }

  void _stopPoll() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }
}
