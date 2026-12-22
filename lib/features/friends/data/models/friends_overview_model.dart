import 'package:guess_party/features/friends/data/models/friend_person_model.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';

class FriendsOverviewModel extends FriendsOverview {
  const FriendsOverviewModel._({
    required super.myFriendCode,
    required super.friends,
    required super.incoming,
    required super.outgoing,
    required super.blocked,
  });

  factory FriendsOverviewModel.fromJson(Object? json) {
    if (json case {
      'me': {'friend_code': final String code},
      'friends': final List<dynamic> friends,
      'incoming': final List<dynamic> incoming,
      'outgoing': final List<dynamic> outgoing,
      'blocked': final List<dynamic> blocked,
    } when code.isNotEmpty) {
      return FriendsOverviewModel._(
        myFriendCode: code,
        friends: _people(friends),
        incoming: _people(incoming),
        outgoing: _people(outgoing),
        blocked: _people(blocked),
      );
    }
    throw const FormatException('Invalid friends overview');
  }

  static List<FriendPersonModel> _people(List<dynamic> rows) =>
      List.unmodifiable(rows.map(FriendPersonModel.tryFromJson).nonNulls);
}
