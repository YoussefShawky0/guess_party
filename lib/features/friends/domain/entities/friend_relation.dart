/// How the signed-in player relates to someone in a room.
///
/// [blocked] means I blocked them. If they blocked me it is [none].
enum FriendRelation { none, outgoing, incoming, friends, blocked }

/// [accepted] when the other side had already asked (or is already a friend).
enum FriendRequestOutcome { sent, accepted }
