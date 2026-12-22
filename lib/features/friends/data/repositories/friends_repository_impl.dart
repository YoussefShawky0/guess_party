import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/data/datasources/friends_remote_data_source.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

class FriendsRepositoryImpl implements FriendsRepository {
  FriendsRepositoryImpl({required this.remoteDataSource});

  final FriendsRemoteDataSource remoteDataSource;

  @override
  ResultFuture<FriendsOverview> getOverview() =>
      _request(remoteDataSource.getOverview);

  @override
  ResultFuture<FriendRequestOutcome> sendRequestByCode(String code) =>
      _request(() => remoteDataSource.sendRequestByCode(code));

  @override
  ResultFuture<FriendRequestOutcome> sendRequestToPlayer(String playerId) =>
      _request(() => remoteDataSource.sendRequestToPlayer(playerId));

  @override
  ResultVoid respondToRequest({required String userId, required bool accept}) =>
      _request(
        () => remoteDataSource.respondToRequest(userId: userId, accept: accept),
      );

  @override
  ResultVoid removeFriend(String userId) =>
      _request(() => remoteDataSource.removeFriend(userId));

  @override
  ResultVoid blockUser(String userId) =>
      _request(() => remoteDataSource.blockUser(userId));

  @override
  ResultVoid unblockUser(String userId) =>
      _request(() => remoteDataSource.unblockUser(userId));

  @override
  ResultFuture<Map<String, FriendRelation>> getRoomRelations(String roomId) =>
      _request(() => remoteDataSource.getRoomRelations(roomId));

  @override
  ResultVoid inviteToRoom({required String roomId, required String friendId}) =>
      _request(
        () => remoteDataSource.inviteToRoom(roomId: roomId, friendId: friendId),
      );

  @override
  ResultFuture<List<FriendRoomInvite>> getMyRoomInvites() =>
      _request(remoteDataSource.getMyRoomInvites);

  @override
  Stream<void> watchMyRoomInviteChanges({required String userId}) =>
      remoteDataSource.watchMyRoomInviteChanges(userId: userId);

  @override
  ResultFuture<JoinedFriendRoom> acceptRoomInvite(String inviteId) =>
      _request(() => remoteDataSource.acceptRoomInvite(inviteId));

  @override
  ResultVoid declineRoomInvite(String inviteId) =>
      _request(() => remoteDataSource.declineRoomInvite(inviteId));

  @override
  ResultFuture<FriendHistory> getHistory(String friendId) =>
      _request(() => remoteDataSource.getHistory(friendId));

  ResultFuture<T> _request<T>(Future<T> Function() request) async {
    try {
      return Right(await request());
    } catch (error) {
      return Left(ServerFailure.from(error));
    }
  }
}
