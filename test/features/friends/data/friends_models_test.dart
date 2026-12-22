import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/friends/data/models/friend_relation_model.dart';
import 'package:guess_party/features/friends/data/models/friend_room_invite_model.dart';
import 'package:guess_party/features/friends/data/models/friends_overview_model.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';

const _person = {
  'user_id': 'friend',
  'display_name': 'Friend',
  'avatar_id': 'a02',
};

void main() {
  test('reads the overview and skips malformed people in each list', () {
    final rows = [
      null,
      {..._person, 'user_id': 42},
      {..._person, 'display_name': null},
      {..._person, 'avatar_id': 42},
      {..._person, 'friend_code': 'SHOULDNOTBEUSED'},
      {..._person, 'user_id': 'other', 'avatar_id': null},
    ];
    final overview = FriendsOverviewModel.fromJson({
      'me': {..._person, 'friend_code': 'ABCDEFGH'},
      'friends': rows,
      'incoming': rows,
      'outgoing': rows,
      'blocked': rows,
    });

    expect(overview.myFriendCode, 'ABCDEFGH');
    for (final people in [
      overview.friends,
      overview.incoming,
      overview.outgoing,
      overview.blocked,
    ]) {
      expect(people.map((person) => person.userId), ['friend', 'other']);
      expect(people.first.displayName, 'Friend');
      expect(people.map((person) => person.avatarId), ['a02', null]);
    }
    expect(() => FriendsOverviewModel.fromJson({}), throwsFormatException);
  });

  test('reads known relations and request outcomes', () {
    final relations = friendRelationsFromJson([
      for (final relation in FriendRelation.values)
        {'player_id': relation.name, 'relation': relation.name},
      {'player_id': 'unknown', 'relation': 'future_value'},
      {'player_id': 123, 'relation': 'friends'},
      null,
    ]);
    expect(relations, FriendRelation.values.asNameMap());
    expect(
      friendRequestOutcomeFromJson({'status': 'sent'}),
      FriendRequestOutcome.sent,
    );
    expect(
      friendRequestOutcomeFromJson({'status': 'accepted'}),
      FriendRequestOutcome.accepted,
    );
    expect(
      () => friendRequestOutcomeFromJson({'status': 'other'}),
      throwsFormatException,
    );
  });

  test('parses fractional or integer expiry, preserving invite order', () {
    final invites = FriendRoomInviteModel.listFromJson([
      {
        'id': 'new',
        'room_id': 'room',
        'expires_in_seconds': 3.25,
        'inviter': _person,
      },
      {
        'id': 'malformed',
        'room_id': 'room',
        'expires_in_seconds': 4,
        'inviter': {},
      },
      {
        'id': 'old',
        'room_id': 'room',
        'expires_in_seconds': 2,
        'inviter': _person,
      },
    ]);
    expect(invites.map((invite) => invite.id), ['new', 'old']);
    expect(invites.map((invite) => invite.expiresIn), [
      const Duration(milliseconds: 3250),
      const Duration(seconds: 2),
    ]);
    expect(invites.first.roomId, 'room');
    expect(invites.first.inviter.userId, 'friend');
    final joined = JoinedFriendRoomModel.fromJson({
      'room_id': 'room',
      'username': 'Friend 2',
    });
    expect(joined.roomId, 'room');
    expect(joined.username, 'Friend 2');
    expect(() => JoinedFriendRoomModel.fromJson(null), throwsFormatException);
  });
}
