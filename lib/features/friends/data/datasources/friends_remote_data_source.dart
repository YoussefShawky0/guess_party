import 'package:guess_party/features/friends/data/models/friend_history_model.dart';
import 'package:guess_party/features/friends/data/models/friend_relation_model.dart';
import 'package:guess_party/features/friends/data/models/friend_room_invite_model.dart';
import 'package:guess_party/features/friends/data/models/friends_overview_model.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class FriendsRemoteDataSource {
  Future<FriendsOverviewModel> getOverview();
  Future<FriendRequestOutcome> sendRequestByCode(String code);
  Future<FriendRequestOutcome> sendRequestToPlayer(String playerId);
  Future<void> respondToRequest({required String userId, required bool accept});
  Future<void> removeFriend(String userId);
  Future<void> blockUser(String userId);
  Future<void> unblockUser(String userId);
  Future<Map<String, FriendRelation>> getRoomRelations(String roomId);
  Future<void> inviteToRoom({required String roomId, required String friendId});
  Future<List<FriendRoomInviteModel>> getMyRoomInvites();
  Stream<void> watchMyRoomInviteChanges({required String userId});
  Future<JoinedFriendRoomModel> acceptRoomInvite(String inviteId);
  Future<void> declineRoomInvite(String inviteId);
  Future<FriendHistoryModel> getHistory(String friendId);
}

class FriendsRemoteDataSourceImpl implements FriendsRemoteDataSource {
  FriendsRemoteDataSourceImpl({required this.client});

  final SupabaseClient client;

  @override
  Future<FriendsOverviewModel> getOverview() async =>
      FriendsOverviewModel.fromJson(await client.rpc('get_friends_overview'));

  @override
  Future<FriendRequestOutcome> sendRequestByCode(String code) async =>
      friendRequestOutcomeFromJson(
        await client.rpc(
          'send_friend_request_by_code',
          params: {'p_code': code},
        ),
      );

  @override
  Future<FriendRequestOutcome> sendRequestToPlayer(String playerId) async =>
      friendRequestOutcomeFromJson(
        await client.rpc(
          'send_friend_request_to_player',
          params: {'p_player_id': playerId},
        ),
      );

  @override
  Future<void> respondToRequest({
    required String userId,
    required bool accept,
  }) async {
    await client.rpc(
      'respond_friend_request',
      params: {'p_user_id': userId, 'p_accept': accept},
    );
  }

  @override
  Future<void> removeFriend(String userId) async {
    await client.rpc('remove_friend', params: {'p_user_id': userId});
  }

  @override
  Future<void> blockUser(String userId) async {
    await client.rpc('block_user', params: {'p_user_id': userId});
  }

  @override
  Future<void> unblockUser(String userId) async {
    await client.rpc('unblock_user', params: {'p_user_id': userId});
  }

  @override
  Future<Map<String, FriendRelation>> getRoomRelations(String roomId) async =>
      friendRelationsFromJson(
        await client.rpc(
          'get_room_friend_relations',
          params: {'p_room_id': roomId},
        ),
      );

  @override
  Future<void> inviteToRoom({
    required String roomId,
    required String friendId,
  }) async {
    await client.rpc(
      'invite_friend_to_room',
      params: {'p_room_id': roomId, 'p_friend_id': friendId},
    );
  }

  @override
  Future<List<FriendRoomInviteModel>> getMyRoomInvites() async =>
      FriendRoomInviteModel.listFromJson(
        await client.rpc('get_my_room_invites'),
      );

  @override
  Stream<void> watchMyRoomInviteChanges({required String userId}) => client
      .from('friend_room_invites')
      .stream(primaryKey: ['id'])
      .eq('invitee_id', userId)
      .map<void>((_) {});

  @override
  Future<JoinedFriendRoomModel> acceptRoomInvite(String inviteId) async =>
      JoinedFriendRoomModel.fromJson(
        await client.rpc(
          'respond_friend_room_invite',
          params: {'p_invite_id': inviteId, 'p_accept': true},
        ),
      );

  @override
  Future<void> declineRoomInvite(String inviteId) async {
    await client.rpc(
      'respond_friend_room_invite',
      params: {'p_invite_id': inviteId, 'p_accept': false},
    );
  }

  @override
  Future<FriendHistoryModel> getHistory(String friendId) async =>
      FriendHistoryModel.fromJson(
        await client.rpc(
          'get_friend_history',
          params: {'p_friend_id': friendId},
        ),
      );
}
