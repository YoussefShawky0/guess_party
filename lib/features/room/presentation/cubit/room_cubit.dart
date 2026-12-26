import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/entities/room_session.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/room_watcher.dart';
import 'package:uuid/uuid.dart';
import 'package:guess_party/features/room/presentation/coordinators/room_session_coordinator.dart';

part 'room_state.dart';

class RoomCubit extends Cubit<RoomState> implements RoomSessionCoordinator {
  final RoomRepository _repository;
  final AnalyticsService _analytics;
  final Duration _pollFallbackInterval;
  late final RoomWatcher _watcher = RoomWatcher(
    repository: _repository,
    pollInterval: _pollFallbackInterval,
    isClosed: () => isClosed,
    onRoom: _emitWatchedRoom,
    onPlayers: _emitWatchedPlayers,
    onRoomStreamError: () {
      if (!isClosed && state is! RoomDetailsLoaded) {
        emit(const RoomError(AppErrorCode.network));
      }
    },
  );
  String? _watchedRoomId;
  int _roomRead = 0;
  bool _startingGame = false;
  String? _createRequestId;
  String? _createRequestFingerprint;

  /// Last roster from the players stream. The stream can emit before the room
  /// details load; without this the roster is dropped and the waiting room
  /// stays on "Syncing your player..." until the next players change.
  List<Player>? _latestPlayers;

  @override
  int get activeSessionSubscriptionCount => _watcher.activeCount;

  RoomCubit({
    required RoomRepository repository,
    Duration pollFallbackInterval = const Duration(seconds: 10),
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       _pollFallbackInterval = pollFallbackInterval,
       super(RoomInitial());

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

    final roster = _CreateRoster(
      isLocal: gameMode == GameConstants.gameModeLocal,
      username: username,
      names: localPlayerNames,
      avatarIds: localPlayerAvatarIds,
    );
    final requestId = _requestIdFor(
      [
        category,
        maxRounds,
        maxPlayers,
        roundDuration,
        gameMode,
        roster.hostUsername,
        ...roster.localNames,
      ].join('|'),
    );

    final roomResult = await _repository.createRoom(
      requestId: requestId,
      category: category,
      maxRounds: maxRounds,
      maxPlayers: maxPlayers,
      roundDuration: roundDuration,
      gameMode: gameMode,
      hostUsername: roster.hostUsername,
      localNames: roster.otherNames,
      hostAvatarId: roster.hostAvatarId,
      localAvatarIds: roster.otherAvatarIds,
    );

    _finishCreate(
      roomResult,
      RoomCreatedEvent(mode: gameMode, category: category),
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

    final roster = _CreateRoster(
      isLocal: seed.gameMode == GameConstants.gameModeLocal,
      username: username,
      names: localPlayerNames,
      avatarIds: localPlayerAvatarIds,
    );
    final requestId = _requestIdFor(
      [
        'rematch',
        seed.previousRoomId,
        category,
        maxRounds,
        maxPlayers,
        roundDuration,
        roster.hostUsername,
        ...roster.localNames,
      ].join('|'),
    );

    final result = await _repository.createRematch(
      requestId: requestId,
      previousRoomId: seed.previousRoomId,
      category: category,
      maxRounds: maxRounds,
      maxPlayers: maxPlayers,
      roundDuration: roundDuration,
      hostUsername: roster.hostUsername,
      localNames: roster.otherNames,
      hostAvatarId: roster.hostAvatarId,
      localAvatarIds: roster.otherAvatarIds,
    );

    _finishCreate(result, RematchStartedEvent(mode: seed.gameMode));
  }

  /// A retry of the same request reuses its id, so the server can tell it is
  /// the same request; any change of [fingerprint] starts a new one.
  String _requestIdFor(String fingerprint) {
    if (_createRequestFingerprint != fingerprint) {
      _createRequestId = const Uuid().v4();
      _createRequestFingerprint = fingerprint;
    }
    return _createRequestId ??= const Uuid().v4();
  }

  void _finishCreate(
    Either<Failure, RoomSession> result,
    AnalyticsEvent event,
  ) {
    if (isClosed) return;

    if (result.isLeft()) {
      emit(RoomError(result.fold((f) => f.code, (_) => AppErrorCode.unknown)));
      return;
    }
    final session = result.getOrElse(() => throw StateError('unreachable'));
    _createRequestId = null;
    _createRequestFingerprint = null;
    _analytics.track(event);
    emit(
      RoomWithPlayerCreated(room: session.room, player: session.currentPlayer),
    );
  }

  Future<void> loadRoomDetails({required String roomId}) async {
    if (isClosed) return;
    final request = ++_roomRead;
    final roomEventArrived = _watcher.trackRoomEvents();
    final shown = state;
    if (shown is! RoomDetailsLoaded || shown.room.id != roomId) {
      emit(RoomLoading());
    }

    final result = await _repository.getRoomDetails(roomId: roomId);

    if (isClosed || request != _roomRead || roomEventArrived()) return;

    result.fold((failure) {
      if (state is! RoomDetailsLoaded) emit(RoomError(failure.code));
    }, _emitWatchedRoom);
  }

  @override
  Future<void> watchRoomStatus({required String roomId}) {
    if (isClosed) return Future<void>.value();
    if (_watchedRoomId != null && _watchedRoomId != roomId) {
      _latestPlayers = null;
    }
    _watchedRoomId = roomId;
    return _watcher.watch(roomId);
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
    await _watcher.cancel();
    return super.close();
  }
}

/// The names and avatars a create request sends. Shared-Device mode (local)
/// sends the first name as the host and the rest as the other players;
/// Online Mode sends [username] and no names. Avatars travel with the names:
/// the first avatar is the host's.
class _CreateRoster {
  final List<String> localNames;
  final String hostUsername;
  final List<String> otherNames;
  final String? hostAvatarId;
  final List<String?> otherAvatarIds;

  _CreateRoster._({
    required this.localNames,
    required this.hostUsername,
    required this.otherNames,
    required this.hostAvatarId,
    required this.otherAvatarIds,
  });

  factory _CreateRoster({
    required bool isLocal,
    required String username,
    required List<String>? names,
    required List<String?>? avatarIds,
  }) {
    final localNames = isLocal ? (names ?? const <String>[]) : const <String>[];
    return _CreateRoster._(
      localNames: localNames,
      hostUsername: localNames.isNotEmpty ? localNames.first : username,
      otherNames: localNames.length > 1 ? localNames.sublist(1) : const [],
      hostAvatarId:
          localNames.isNotEmpty && avatarIds != null && avatarIds.isNotEmpty
          ? avatarIds.first
          : null,
      otherAvatarIds:
          localNames.length > 1 && avatarIds != null && avatarIds.length > 1
          ? avatarIds.sublist(1)
          : const [],
    );
  }
}
