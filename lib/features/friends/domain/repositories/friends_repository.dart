import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';

abstract class FriendsRepository {
  ResultFuture<FriendsOverview> getOverview();

  /// [code] as typed; the server ignores case, spaces and dashes.
  ResultFuture<FriendRequestOutcome> sendRequestByCode(String code);

  /// [playerId] is a `players` row of an Online room we both belong to.
  ResultFuture<FriendRequestOutcome> sendRequestToPlayer(String playerId);

  ResultVoid respondToRequest({required String userId, required bool accept});

  /// Removes a friend or cancels a request I sent.
  ResultVoid removeFriend(String userId);

  ResultVoid blockUser(String userId);

  ResultVoid unblockUser(String userId);

  /// Relation per player id, without the signed-in player.
  ResultFuture<Map<String, FriendRelation>> getRoomRelations(String roomId);

  ResultVoid inviteToRoom({required String roomId, required String friendId});

  ResultFuture<List<FriendRoomInvite>> getMyRoomInvites();

  /// Fires when an invite for [userId] may have changed, including once after
  /// each (re)connect. Carries no data: call [getMyRoomInvites].
  Stream<void> watchMyRoomInviteChanges({required String userId});

  ResultFuture<JoinedFriendRoom> acceptRoomInvite(String inviteId);

  ResultVoid declineRoomInvite(String inviteId);

  /// What I and the accepted friend [friendId] did together online. Fails with
  /// `AppErrorCode.notFriends` for anyone who is not an accepted friend.
  ResultFuture<FriendHistory> getHistory(String friendId);
}
