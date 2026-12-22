import 'package:guess_party/features/friends/data/models/friend_person_model.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';

class FriendRoomInviteModel extends FriendRoomInvite {
  const FriendRoomInviteModel._({
    required super.id,
    required super.roomId,
    required super.expiresIn,
    required super.inviter,
  });

  factory FriendRoomInviteModel.fromJson(Object? json) {
    if (json case {
      'id': final String id,
      'room_id': final String roomId,
      'expires_in_seconds': final num seconds,
      'inviter': final Object? inviter,
    } when id.isNotEmpty && roomId.isNotEmpty && seconds.isFinite) {
      return FriendRoomInviteModel._(
        id: id,
        roomId: roomId,
        expiresIn: Duration(
          microseconds: (seconds * Duration.microsecondsPerSecond).round(),
        ),
        inviter: FriendPersonModel.fromJson(inviter),
      );
    }
    throw const FormatException('Invalid friend room invite');
  }

  static List<FriendRoomInviteModel> listFromJson(Object? json) {
    if (json is! List) {
      throw const FormatException('Invalid friend room invites');
    }
    final invites = <FriendRoomInviteModel>[];
    for (final row in json) {
      try {
        invites.add(FriendRoomInviteModel.fromJson(row));
      } on FormatException {
        // A malformed inviter or invite should not hide the other invites.
      }
    }
    return List.unmodifiable(invites);
  }
}

class JoinedFriendRoomModel extends JoinedFriendRoom {
  const JoinedFriendRoomModel._({
    required super.roomId,
    required super.username,
  });

  factory JoinedFriendRoomModel.fromJson(Object? json) {
    if (json case {
      'room_id': final String roomId,
      'username': final String username,
    } when roomId.isNotEmpty && username.isNotEmpty) {
      return JoinedFriendRoomModel._(roomId: roomId, username: username);
    }
    throw const FormatException('Invalid joined friend room');
  }
}
