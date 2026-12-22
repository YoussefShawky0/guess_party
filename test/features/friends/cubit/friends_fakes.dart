import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

Either<Failure, T> failed<T>(AppErrorCode code) =>
    Left(ServerFailure('test failure', code: code));

const person = FriendPerson(userId: 'other', displayName: 'Friend');
const joined = JoinedFriendRoom(roomId: 'room', username: 'Guest 2');

FriendRoomInvite card(
  String id, {
  Duration expiresIn = const Duration(minutes: 2),
}) => FriendRoomInvite(
  id: id,
  roomId: 'room',
  inviter: person,
  expiresIn: expiresIn,
);

class RecordingAnalytics implements AnalyticsService {
  final events = <AnalyticsEvent>[];

  @override
  Future<void> log(AnalyticsEvent event) async => events.add(event);
}

class FakeFriendsRepository extends Fake implements FriendsRepository {
  final overviews = <Completer<Either<Failure, FriendsOverview>>>[];
  final roomRelations =
      <Completer<Either<Failure, Map<String, FriendRelation>>>>[];
  final invites = <Completer<Either<Failure, List<FriendRoomInvite>>>>[];
  final histories = <Completer<Either<Failure, FriendHistory>>>[];
  final historyRequests = <String>[];
  final writes = <Object>[];
  final watchedUsers = <String>[];
  final signalStreams = <StreamController<void>>[];
  int activeSubscriptions = 0;

  ResultFuture<FriendRequestOutcome> Function()? request;
  ResultVoid Function()? write;
  ResultFuture<JoinedFriendRoom> Function()? accept;

  @override
  ResultFuture<FriendsOverview> getOverview() {
    final response = Completer<Either<Failure, FriendsOverview>>();
    overviews.add(response);
    return response.future;
  }

  @override
  ResultFuture<Map<String, FriendRelation>> getRoomRelations(String roomId) {
    final response = Completer<Either<Failure, Map<String, FriendRelation>>>();
    roomRelations.add(response);
    return response.future;
  }

  @override
  ResultFuture<List<FriendRoomInvite>> getMyRoomInvites() {
    final response = Completer<Either<Failure, List<FriendRoomInvite>>>();
    invites.add(response);
    return response.future;
  }

  @override
  ResultFuture<FriendHistory> getHistory(String friendId) {
    historyRequests.add(friendId);
    final response = Completer<Either<Failure, FriendHistory>>();
    histories.add(response);
    return response.future;
  }

  @override
  Stream<void> watchMyRoomInviteChanges({required String userId}) {
    watchedUsers.add(userId);
    final stream = StreamController<void>(
      onListen: () {
        activeSubscriptions++;
      },
      onCancel: () async {
        activeSubscriptions--;
      },
    );
    signalStreams.add(stream);
    return stream.stream;
  }

  @override
  ResultFuture<FriendRequestOutcome> sendRequestByCode(String code) async {
    writes.add(('code', code));
    return request == null
        ? const Right(FriendRequestOutcome.sent)
        : request!();
  }

  @override
  ResultFuture<FriendRequestOutcome> sendRequestToPlayer(
    String playerId,
  ) async {
    writes.add(('player', playerId));
    return request == null
        ? const Right(FriendRequestOutcome.sent)
        : request!();
  }

  ResultVoid _write(Object arguments) async {
    writes.add(arguments);
    return write == null ? const Right(null) : write!();
  }

  @override
  ResultVoid respondToRequest({required String userId, required bool accept}) =>
      _write(('respond', userId, accept));

  @override
  ResultVoid removeFriend(String userId) => _write(('remove', userId));

  @override
  ResultVoid blockUser(String userId) => _write(('block', userId));

  @override
  ResultVoid unblockUser(String userId) => _write(('unblock', userId));

  @override
  ResultVoid inviteToRoom({required String roomId, required String friendId}) =>
      _write(('invite', roomId, friendId));

  @override
  ResultFuture<JoinedFriendRoom> acceptRoomInvite(String inviteId) async {
    writes.add(('accept', inviteId));
    return accept == null ? const Right(joined) : accept!();
  }

  @override
  ResultVoid declineRoomInvite(String inviteId) =>
      _write(('decline', inviteId));
}
