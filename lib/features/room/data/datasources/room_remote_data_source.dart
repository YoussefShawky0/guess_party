import 'dart:async';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:guess_party/core/data/room_players_watcher.dart';
import 'package:guess_party/features/auth/data/models/player_model.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/data/models/room_invite_model.dart';
import 'package:guess_party/features/room/data/models/room_model.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/domain/entities/room_invite.dart';
import 'package:guess_party/features/room/domain/entities/room_session.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class RoomRemoteDataSource {
  Future<RoomSession> createRoom({
    required String requestId,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String gameMode,
    required String hostUsername,
    required List<String> localNames,
    String? hostAvatarId,
    List<String?> localAvatarIds = const [],
  });

  Future<RoomSession> joinRoom({
    required String roomCode,
    required String username,
  });

  Future<RoomSession> createRematch({
    required String requestId,
    required String previousRoomId,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String hostUsername,
    required List<String> localNames,
    String? hostAvatarId,
    List<String?> localAvatarIds = const [],
  });

  /// Returns `null` when the invite is declined.
  Future<RoomSession?> respondToRematchInvite({
    required String roomId,
    required bool accept,
  });

  Stream<List<RoomInvite>> watchRoomInvites({required String roomId});

  Stream<List<RoomInvite>> watchMyRematchInvites({
    required String previousRoomId,
    required String userId,
  });

  Future<Room> getRoomDetails({required String roomId});

  Stream<Room> watchRoomDetails({required String roomId});

  Stream<List<Player>> watchRoomPlayers({required String roomId});

  Future<List<Player>> getRoomPlayers({required String roomId});

  Future<String> startGame(String roomId);

  Future<void> updatePlayerStatus({
    required String playerId,
    required bool isOnline,
  });

  Future<void> markStalePlayersOffline({
    required String roomId,
    required int staleSeconds,
  });

  Future<void> leaveRoom({
    required String playerId,
    required String roomId,
    required bool isHost,
  });
}

class RoomRemoteDataSourceImpl implements RoomRemoteDataSource {
  final SupabaseClient client;

  RoomRemoteDataSourceImpl({required this.client});

  /// The avatar to send for the signed-in user: [picked] when valid, else the
  /// one saved on their profile, else the stable default for their user id.
  String? _hostAvatar(String? picked) {
    final user = client.auth.currentUser;
    return avatarForRequest(
      picked,
      userId: user?.id,
      metadata: user?.userMetadata,
    );
  }

  @visibleForTesting
  static String? avatarForRequest(
    String? picked, {
    required String? userId,
    required Map<String, dynamic>? metadata,
  }) {
    if (AvatarCatalog.isValid(picked)) return picked;
    if (userId == null) return null;
    final saved = metadata?['avatar_id'];
    return saved is String && AvatarCatalog.isValid(saved)
        ? saved
        : AvatarCatalog.defaultFor(userId);
  }

  static List<String?> _sanitized(List<String?> ids) =>
      ids.map((id) => AvatarCatalog.isValid(id) ? id : null).toList();

  @override
  Future<RoomSession> createRoom({
    required String requestId,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String gameMode,
    required String hostUsername,
    required List<String> localNames,
    String? hostAvatarId,
    List<String?> localAvatarIds = const [],
  }) async {
    final response = await client.rpc(
      'create_room',
      params: {
        'p_request_id': requestId,
        'p_category': category,
        'p_max_rounds': maxRounds,
        'p_max_players': maxPlayers,
        'p_round_duration': roundDuration,
        'p_game_mode': gameMode,
        'p_host_username': hostUsername,
        'p_local_names': localNames,
        'p_avatar_id': _hostAvatar(hostAvatarId),
        'p_local_avatar_ids': _sanitized(localAvatarIds),
      },
    );
    return _parseCreatedSession(Map<String, dynamic>.from(response as Map));
  }

  @override
  Future<RoomSession> joinRoom({
    required String roomCode,
    required String username,
  }) async {
    final response = await client.rpc(
      'join_room',
      params: {
        'p_room_code': roomCode,
        'p_username': username,
        'p_avatar_id': _hostAvatar(null),
      },
    );
    return _parseJoinedSession(Map<String, dynamic>.from(response as Map));
  }

  @override
  Future<RoomSession> createRematch({
    required String requestId,
    required String previousRoomId,
    required String category,
    required int maxRounds,
    required int maxPlayers,
    required int roundDuration,
    required String hostUsername,
    required List<String> localNames,
    String? hostAvatarId,
    List<String?> localAvatarIds = const [],
  }) async {
    final response = await client.rpc(
      'create_rematch',
      params: {
        'p_previous_room_id': previousRoomId,
        'p_request_id': requestId,
        'p_category': category,
        'p_max_rounds': maxRounds,
        'p_max_players': maxPlayers,
        'p_round_duration': roundDuration,
        'p_host_username': hostUsername,
        'p_local_names': localNames,
        'p_avatar_id': _hostAvatar(hostAvatarId),
        'p_local_avatar_ids': _sanitized(localAvatarIds),
      },
    );
    return _parseCreatedSession(Map<String, dynamic>.from(response as Map));
  }

  @override
  Future<RoomSession?> respondToRematchInvite({
    required String roomId,
    required bool accept,
  }) async {
    final response = await client.rpc(
      'respond_rematch_invite',
      params: {'p_room_id': roomId, 'p_accept': accept},
    );
    if (!accept || response == null) return null;
    return _parseJoinedSession(Map<String, dynamic>.from(response as Map));
  }

  @override
  Stream<List<RoomInvite>> watchRoomInvites({required String roomId}) {
    return client
        .from('room_invites')
        .stream(primaryKey: ['room_id', 'user_id'])
        .eq('room_id', roomId)
        .map((rows) => roomInvitesFromRows(rows.cast<Map<String, dynamic>>()));
  }

  @override
  Stream<List<RoomInvite>> watchMyRematchInvites({
    required String previousRoomId,
    required String userId,
  }) {
    return client
        .from('room_invites')
        .stream(primaryKey: ['room_id', 'user_id'])
        .eq('user_id', userId)
        .map(
          (rows) => myRematchInvitesFromRows(
            rows.cast<Map<String, dynamic>>(),
            previousRoomId: previousRoomId,
          ),
        );
  }

  @override
  Future<Room> getRoomDetails({required String roomId}) async {
    final response = await client
        .from('rooms')
        .select()
        .eq('id', roomId)
        .single();

    return RoomModel.fromJson(response);
  }

  @override
  Stream<Room> watchRoomDetails({required String roomId}) {
    late final StreamController<Room> controller;
    RealtimeChannel? channel;

    Future<void> emitCurrentRoom() async {
      try {
        final room = await getRoomDetails(roomId: roomId);
        if (!controller.isClosed) {
          controller.add(room);
        }
      } catch (e, stackTrace) {
        if (!controller.isClosed) {
          controller.addError(e, stackTrace);
        }
      }
    }

    controller = StreamController<Room>(
      onListen: () {
        unawaited(emitCurrentRoom());

        final realtimeChannel = client.channel('room_details_$roomId');
        realtimeChannel.onPostgresChanges(
          event: PostgresChangeEvent.update,
          schema: 'public',
          table: 'rooms',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'id',
            value: roomId,
          ),
          callback: (payload) {
            try {
              controller.add(RoomModel.fromJson(payload.newRecord));
            } catch (_) {
              unawaited(emitCurrentRoom());
            }
          },
        );

        realtimeChannel.subscribe((status, error) {
          if (error != null && !controller.isClosed) {
            controller.addError(error);
          }
        });

        channel = realtimeChannel;
      },
      onCancel: () async {
        final activeChannel = channel;
        channel = null;
        if (activeChannel != null) {
          await activeChannel.unsubscribe();
        }
      },
    );

    return controller.stream;
  }

  @override
  Future<List<Player>> getRoomPlayers({required String roomId}) async {
    final response = await client
        .from('players')
        .select()
        .eq('room_id', roomId)
        .eq('is_online', true)
        .order('created_at', ascending: true);

    return (response as List)
        .map((player) => PlayerModel.fromJson(player))
        .toList();
  }

  @override
  Stream<List<Player>> watchRoomPlayers({required String roomId}) {
    return watchRoomPlayersStream(client, roomId: roomId, onlineOnly: true);
  }

  @override
  Future<String> startGame(String roomId) async {
    final response = await client.rpc(
      'start_game',
      params: {'p_room_id': roomId},
    );
    return response as String;
  }

  @override
  Future<void> updatePlayerStatus({
    required String playerId,
    required bool isOnline,
  }) async {
    await client
        .from('players')
        .update({
          'is_online': isOnline,
          'last_seen_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', playerId);
  }

  @override
  Future<void> markStalePlayersOffline({
    required String roomId,
    required int staleSeconds,
  }) async {
    await client.rpc(
      'mark_stale_players_offline',
      params: {'p_room_id': roomId, 'p_stale_seconds': staleSeconds},
    );
  }

  @override
  Future<void> leaveRoom({
    required String playerId,
    required String roomId,
    required bool isHost,
  }) async {
    // Host migration / empty-room cleanup is handled in database triggers.
    // Leaving client only marks its own player as offline.
    final _ = isHost;
    await client
        .from('players')
        .update({
          'is_online': false,
          'last_seen_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', playerId);
  }

  RoomSession _parseJoinedSession(Map<String, dynamic> json) {
    final room = RoomModel.fromJson(
      Map<String, dynamic>.from(json['room'] as Map),
    );
    final player = PlayerModel.fromJson(
      Map<String, dynamic>.from(json['player'] as Map),
    );
    return RoomSession(room: room, currentPlayer: player, players: [player]);
  }

  RoomSession _parseCreatedSession(Map<String, dynamic> json) {
    final room = RoomModel.fromJson(
      Map<String, dynamic>.from(json['room'] as Map),
    );
    final players = (json['players'] as List)
        .map(
          (value) =>
              PlayerModel.fromJson(Map<String, dynamic>.from(value as Map)),
        )
        .toList(growable: false);
    final currentPlayer = players.firstWhere((player) => player.isHost);
    return RoomSession(
      room: room,
      currentPlayer: currentPlayer,
      players: players,
    );
  }
}
