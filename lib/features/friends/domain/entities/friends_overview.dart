import 'package:equatable/equatable.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';

/// Everything the Friends screen shows, loaded in one call.
class FriendsOverview extends Equatable {
  /// The signed-in player's own code: 8 characters, no separators.
  final String myFriendCode;
  final List<FriendPerson> friends;

  /// People waiting for my answer.
  final List<FriendPerson> incoming;

  /// People who have not answered me yet.
  final List<FriendPerson> outgoing;

  /// People I blocked.
  final List<FriendPerson> blocked;

  const FriendsOverview({
    required this.myFriendCode,
    this.friends = const [],
    this.incoming = const [],
    this.outgoing = const [],
    this.blocked = const [],
  });

  @override
  List<Object?> get props => [
    myFriendCode,
    friends,
    incoming,
    outgoing,
    blocked,
  ];
}
