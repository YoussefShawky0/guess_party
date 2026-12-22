import 'package:equatable/equatable.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';

/// A friend asks me to join their waiting room.
class FriendRoomInvite extends Equatable {
  final String id;
  final String roomId;
  final FriendPerson inviter;

  /// Time left when the server answered; independent of the phone clock.
  final Duration expiresIn;

  const FriendRoomInvite({
    required this.id,
    required this.roomId,
    required this.inviter,
    required this.expiresIn,
  });

  @override
  List<Object?> get props => [id, roomId, inviter, expiresIn];
}

/// Result of accepting a [FriendRoomInvite]. [username] may carry a numeric
/// suffix when the player's name was taken in that room.
class JoinedFriendRoom extends Equatable {
  final String roomId;
  final String username;

  const JoinedFriendRoom({required this.roomId, required this.username});

  @override
  List<Object?> get props => [roomId, username];
}
