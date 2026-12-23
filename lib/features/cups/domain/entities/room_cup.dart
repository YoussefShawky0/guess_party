import 'package:equatable/equatable.dart';

/// The cup a room plays for.
class CupRef extends Equatable {
  const CupRef({required this.id, required this.name});

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

/// What a finished room did for me in its cup.
class CupResult extends Equatable {
  /// The room finished but is not a cup game, or I do not count in it.
  const CupResult.notCounted()
    : counted = false,
      points = 0,
      gamePlace = null,
      total = null,
      place = null;

  const CupResult.counted({
    required this.points,
    required this.gamePlace,
    required this.total,
    required this.place,
  }) : counted = true;

  final bool counted;

  /// Cup points this game gave me (0 to 3).
  final int points;

  /// My place in this game, 1 or more.
  final int? gamePlace;

  /// My cup points after this game.
  final int? total;

  /// My place in the cup after this game.
  final int? place;

  @override
  List<Object?> get props => [counted, points, gamePlace, total, place];
}

/// `get_room_cup` and `set_room_cup`: the cup of a room and, once the room is
/// finished, what it meant for me.
class RoomCup extends Equatable {
  const RoomCup({
    required this.cup,
    required this.isMember,
    required this.membersInRoom,
    required this.result,
  });

  /// The room has no cup.
  const RoomCup.none()
    : cup = null,
      isMember = false,
      membersInRoom = 0,
      result = null;

  final CupRef? cup;

  /// I am an active member of [cup].
  final bool isMember;

  /// Cup members in the room right now.
  final int membersInRoom;

  /// Null until the room is finished.
  final CupResult? result;

  @override
  List<Object?> get props => [cup, isMember, membersInRoom, result];
}
