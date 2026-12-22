import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';

Map<String, FriendRelation> friendRelationsFromJson(Object? json) {
  if (json is! List) {
    throw const FormatException('Invalid room friend relations');
  }
  final relations = <String, FriendRelation>{};
  final relationsByName = FriendRelation.values.asNameMap();
  for (final row in json) {
    if (row case {
      'player_id': final String playerId,
      'relation': final String name,
    } when playerId.isNotEmpty) {
      final relation = relationsByName[name];
      if (relation != null) relations[playerId] = relation;
    }
  }
  return Map.unmodifiable(relations);
}

FriendRequestOutcome friendRequestOutcomeFromJson(Object? json) =>
    switch (json) {
      {'status': 'sent'} => FriendRequestOutcome.sent,
      {'status': 'accepted'} => FriendRequestOutcome.accepted,
      _ => throw const FormatException('Invalid friend request outcome'),
    };
