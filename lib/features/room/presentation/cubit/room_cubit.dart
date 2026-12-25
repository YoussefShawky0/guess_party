import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:uuid/uuid.dart';
import 'package:guess_party/features/room/presentation/coordinators/room_session_coordinator.dart';

part 'room_state.dart';

class RoomCubit extends Cubit<RoomState> implements RoomSessionCoordinator {
  final RoomRepository _repository;
  final AnalyticsService _analytics;
  StreamSubscription<Room>? _roomDetailsSubscription;
  StreamSubscription<List<Player>>? _roomPlayersSubscription;
  Timer? _roomDetailsPollTimer;
  int _watchGeneration = 0;
  int _pollRequest = 0;
  int _appliedPoll = 0;
  int _appliedRosterPoll = 0;
  int _roomEvents = 0;
  int _rosterEvents = 0;
  String? _watchedRoomId;
  int _roomRead = 0;
  bool _startingGame = false;
  final Duration _pollFallbackInterval;
  bool _roomStreamHealthy = true;
  bool _playersStreamHealthy = true;
  String? _createRequestId;
  String? _createRequestFingerprint;

  /// Last roster from the players stream. The stream can emit before the room
  /// details load; without this the roster is dropped and the waiting room
  /// stays on "Syncing your player..." until the next players change.
  List<Player>? _latestPlayers;

  @override
  int get activeSessionSubscriptionCount =>
      (_roomDetailsSubscription == null ? 0 : 1) +
      (_roomPlayersSubscription == null ? 0 : 1);

  RoomCubit({
    required RoomRepository repository,
    Duration pollFallbackInterval = const Duration(seconds: 10),
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       _pollFallbackInterval = pollFallbackInterval,
       super(RoomInitial());

  /// Avatars travel with the names: the first name is the host, so its
  /// avatar is the host avatar and the rest belong to the other players.
  static String? _hostAvatarOf(List<String?>? ids, List<String> names) =>
      names.isNotEmpty && ids != null && ids.isNotEmpty ? ids.first : null;

  static List<String?> _localAvatarsOf(
    List<String?>? ids,
    List<String> names,
  ) => names.length > 1 && ids != null && ids.length > 1
      ? ids.sublist(1)
      : const [];

  Future<void> createNewRoom({
    required String category,
    required int maxRounds,
    required String username,
    required int maxPlayers,
    required int roundDuration,
    required String gameMode,
    List<String>? localPlayerNames,
    List<String?>? localPlayerAvatarIds,
  }) async {
    if (isClosed || state is RoomLoading) return;
    emit(RoomLoading());

    final localNames = gameMode == GameConstants.gameModeLocal
        ? (localPlayerNames ?? const <String>[])
        : const <String>[];
    final hostUsername = localNames.isNotEmpty ? localNames.first : username;
    final fingerprint = [
      category,
      maxRounds,
      maxPlayers,
      roundDuration,
      gameMode,
      hostUsername,
      ...localNames,
    ].join('|');
    if (_createRequestFingerprint != fingerprint) {
      _createRequestId = const Uuid().v4();
      _createRequestFingerprint = fingerprint;
    }
    _createRequestId ??= const Uuid().v4();

    final roomResult = await _repository.createRoom(
      requestId: _createRequestId!,
      category: category,
      maxRounds: maxRounds,
      maxPlayers: maxPlayers,
      roundDuration: roundDuration,
      gameMode: gameMode,
      hostUsername: hostUsername,
      localNames: localNames.length > 1 ? localNames.sublist(1) : const [],
      hostAvatarId: _hostAvatarOf(localPlayerAvatarIds, localNames),
      localAvatarIds: _localAvatarsOf(localPlayerAvatarIds, localNames),
    );

    if (isClosed) return;

    if (roomResult.isLeft()) {
      emit(
        RoomError(roomResult.fold((f) => f.code, (_) => AppErrorCode.unknown)),
      );
      return;
    }
    final session = roomResult.getOrElse(() => throw StateError('unreachable'));
    _createRequestId = null;
    _createRequestFingerprint = null;
    _analytics.track(RoomCreatedEvent(mode: gameMode, category: category));
    emit(
      RoomWithPlayerCreated(room: session.room, player: session.currentPlayer),
    );
  }

  /// Creates the next room after a finished game ("Play Again").
  ///
  /// The game mode comes from [seed] (the server reads it from the previous
  /// room too). Shared-Device mode sends the first local name as the host and
  /// the rest as `localNames`; Online Mode sends [username] and no names.
  Future<void> createRematch({
    required RematchSeed seed,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String username,
    List<String>? localPlayerNames,
    List<String?>? localPlayerAvatarIds,
  }) async {
    if (isClosed || state is RoomLoading) return;
    emit(RoomLoading());

    final localNames = seed.gameMode == GameConstants.gameModeLocal
        ? (localPlayerNames ?? const <String>[])
        : const <String>[];
    final hostUsername = localNames.isNotEmpty ? localNames.first : username;
    final fingerprint = [
      'rematch',
      seed.previousRoomId,
      category,
      maxRounds,
      maxPlayers,
      roundDuration,
      hostUsername,
      ...localNames,
    ].join('|');
    if (_createRequestFingerprint != fingerprint) {
      _createRequestId = const Uuid().v4();
      _createRequestFingerprint = fingerprint;
    }
    _createRequestId ??= const Uuid().v4();

    final result = await _repository.createRematch(
      requestId: _createRequestId!,
      previousRoomId: seed.previousRoomId,
      category: category,
      maxRounds: maxRounds,
      maxPlayers: maxPlayers,
      roundDuration: roundDuration,
      hostUsername: hostUsername,
      localNames: localNames.length > 1 ? localNames.sublist(1) : const [],
      hostAvatarId: _hostAvatarOf(localPlayerAvatarIds, localNames),
      localAvatarIds: _localAvatarsOf(localPlayerAvatarIds, localNames),
    );

    if (isClosed) return;

    if (result.isLeft()) {
      emit(RoomError(result.fold((f) => f.code, (_) => AppErrorCode.unknown)));
      return;
    }
    final session = result.getOrElse(() => throw StateError('unreachable'));
    _createRequestId = null;
    _createRequestFingerprint = null;
    _analytics.track(RematchStartedEvent(mode: seed.gameMode));
    emit(
      RoomWithPlayerCreated(room: session.room, player: session.currentPlayer),
    );
  }

  Future<void> loadRoomDetails({required String roomId}) async {
    if (isClosed) return;
    final request = ++_roomRead;
    final roomEvents = _roomEvents;
    final shown = state;
    if (shown is! RoomDetailsLoaded || shown.room.id != roomId) {
      emit(RoomLoading());
    }

    final result = await _repository.getRoomDetails(roomId: roomId);

    if (isClosed || request != _roomRead || roomEvents != _roomEvents) return;

    result.fold((failure) {
      if (state is! RoomDetailsLoaded) emit(RoomError(failure.code));
    }, _emitWatchedRoom);
  }

  @override
  Future<void> watchRoomStatus({required String roomId}) async {
    if (isClosed) return;
    final generation = ++_watchGeneration;
    if (_watchedRoomId != null && _watchedRoomId != roomId) {
      _latestPlayers = null;
    }
    _watchedRoomId = roomId;
    final details = _roomDetailsSubscription;
    final players = _roomPlayersSubscription;
    _roomDetailsSubscription = null;
    _roomPlayersSubscription = null;
    _stopPollFallback();
    await Future.wait<void>([
      if (details != null) details.cancel(),
      if (players != null) players.cancel(),
    ]);
    if (isClosed || generation != _watchGeneration) return;

    _roomStreamHealthy = true;
    _playersStreamHealthy = true;

    _roomDetailsSubscription = _repository
        .watchRoomDetails(roomId: roomId)
        .listen(
          (room) {
            _roomEvents++;
            _roomStreamHealthy = true;
            _stopPollFallbackIfHealthy();
            _emitWatchedRoom(room);
          },
          onError: (_) {
            _roomStreamHealthy = false;
            _startPollFallback(roomId);
            if (!isClosed && state is! RoomDetailsLoaded) {
              emit(const RoomError(AppErrorCode.network));
            }
          },
        );

    _roomPlayersSubscription = _repository
        .watchRoomPlayers(roomId: roomId)
        .listen(
          (players) {
            _rosterEvents++;
            _playersStreamHealthy = true;
            _stopPollFallbackIfHealthy();
            _emitWatchedPlayers(players);
          },
          onError: (_) {
            // The polling fallback preserves the last roster until Realtime recovers.
            _playersStreamHealthy = false;
            _startPollFallback(roomId);
          },
        );
  }

  /// Polling is only a fallback while Realtime is unavailable.
  void _startPollFallback(String roomId) {
    if (isClosed || _roomDetailsPollTimer?.isActive == true) return;

    _roomDetailsPollTimer = Timer.periodic(_pollFallbackInterval, (
      timer,
    ) async {
      if (isClosed) return;

      final request = ++_pollRequest;
      final roomEvents = _roomEvents;
      final rosterEvents = _rosterEvents;
      final results = await Future.wait([
        _repository.getRoomDetails(roomId: roomId),
        _repository.getRoomPlayers(roomId: roomId),
      ]);

      if (isClosed || !identical(timer, _roomDetailsPollTimer)) return;

      // Each part only gives way to a newer poll that delivered that part,
      // so a failed newer read never hides an older good answer.
      if (roomEvents == _roomEvents && request > _appliedPoll) {
        results[0].fold((_) {}, (room) {
          _appliedPoll = request;
          _emitWatchedRoom(room as Room);
        });
      }
      if (rosterEvents == _rosterEvents && request > _appliedRosterPoll) {
        results[1].fold((_) {}, (players) {
          _appliedRosterPoll = request;
          _emitWatchedPlayers(players as List<Player>);
        });
      }
    });
  }

  void _stopPollFallbackIfHealthy() {
    if (_roomStreamHealthy && _playersStreamHealthy) _stopPollFallback();
  }

  void _stopPollFallback() {
    _roomDetailsPollTimer?.cancel();
    _roomDetailsPollTimer = null;
  }

  void _emitWatchedRoom(Room room) {
    if (isClosed) return;

    final currentState = state;
    if (currentState is RoomDetailsLoaded && currentState.room.id == room.id) {
      final status = currentState.room.status;
      if ((status == 'active' && room.status == 'waiting') ||
          (status == 'finished' && room.status != 'finished')) {
        return;
      }
    }
    emit(
      RoomDetailsLoaded(
        room,
        players: currentState is RoomDetailsLoaded
            ? currentState.players ?? _latestPlayers
            : _latestPlayers,
      ),
    );
  }

  void _emitWatchedPlayers(List<Player> players) {
    if (isClosed) return;
    _latestPlayers = players;
    final current = state;
    if (current is RoomDetailsLoaded) {
      emit(current.copyWith(players: players));
    }
  }

  Future<void> startGameSession(String roomId) async {
    if (isClosed || _startingGame) return;
    _startingGame = true;
    try {
      final result = await _repository.startGame(roomId);
      if (isClosed) return;
      final current = state;
      if (current is RoomDetailsLoaded &&
          (current.room.id != roomId || current.room.status != 'waiting')) {
        return;
      }
      result.fold(
        (failure) => emit(RoomError(failure.code)),
        (_) {}, // Realtime publishes the authoritative room status.
      );
    } finally {
      _startingGame = false;
    }
  }

  Future<void> setPlayerStatus({
    required String playerId,
    required bool isOnline,
  }) async {
    await _repository.updatePlayerStatus(
      playerId: playerId,
      isOnline: isOnline,
    );
  }

  Future<void> cleanUpStalePlayers({
    required String roomId,
    required int staleSeconds,
  }) async {
    // Only clean up stale players in Online Mode; skip for Local Mode
    if (state is RoomWithPlayerCreated) {
      final room = (state as RoomWithPlayerCreated).room;
      if (room.gameMode == GameConstants.gameModeLocal) return;
    } else if (state is RoomDetailsLoaded) {
      final room = (state as RoomDetailsLoaded).room;
      if (room.gameMode == GameConstants.gameModeLocal) return;
    }
    await _repository.markStalePlayersOffline(
      roomId: roomId,
      staleSeconds: staleSeconds,
    );
  }

  Future<void> leaveRoomSession({
    required String playerId,
    required String roomId,
    required bool isHost,
  }) async {
    // Don't emit state since the widget is being disposed
    await _repository.leaveRoom(
      playerId: playerId,
      roomId: roomId,
      isHost: isHost,
    );
  }

  Future<void> joinRoom({
    required String roomCode,
    required String username,
  }) async {
    if (isClosed || state is RoomLoading) return;
    emit(RoomLoading());

    final roomResult = await _repository.joinRoom(
      roomCode: roomCode,
      username: username,
    );

    if (isClosed) return;

    roomResult.fold((failure) => emit(RoomError(failure.code)), (session) {
      _analytics.track(const RoomJoinedEvent());
      emit(
        RoomWithPlayerCreated(
          room: session.room,
          player: session.currentPlayer,
        ),
      );
    });
  }

  @override
  Future<void> close() async {
    _watchGeneration++;
    _stopPollFallback();
    final details = _roomDetailsSubscription;
    final players = _roomPlayersSubscription;
    _roomDetailsSubscription = null;
    _roomPlayersSubscription = null;
    await Future.wait<void>([
      if (details != null) details.cancel(),
      if (players != null) players.cancel(),
    ]);
    return super.close();
  }
}
