import 'package:guess_party/features/cups/data/models/cup_json.dart';
import 'package:guess_party/features/cups/domain/entities/room_cup.dart';

class RoomCupModel extends RoomCup {
  const RoomCupModel._({
    required super.cup,
    required super.isMember,
    required super.membersInRoom,
    required super.result,
  });

  /// `{"cup": null}` means the room has no cup; whatever else comes with it is
  /// ignored. With a cup, every field must be right.
  factory RoomCupModel.fromJson(Object? json) {
    if (json is Map && json.containsKey('cup')) {
      final cup = json['cup'];
      if (cup == null) {
        return const RoomCupModel._(
          cup: null,
          isMember: false,
          membersInRoom: 0,
          result: null,
        );
      }
      if (cup is Map) {
        final id = filledText(cup['id']);
        final name = filledText(cup['name']);
        final isMember = json['is_member'];
        final inRoom = wholeCount(json['members_in_room']);
        if (id != null && name != null && isMember is bool && inRoom != null) {
          return RoomCupModel._(
            cup: CupRef(id: id, name: name),
            isMember: isMember,
            membersInRoom: inRoom,
            result: _result(json['result']),
          );
        }
      }
    }
    throw const FormatException('Invalid room cup');
  }
}

/// Null while the room is not finished. Anything else that is wrong throws.
CupResult? _result(Object? raw) {
  if (raw == null) return null;
  if (raw is Map) {
    final counted = raw['counted'];
    if (counted == false) return const CupResult.notCounted();
    if (counted == true) {
      final points = wholeCount(raw['points']);
      final gamePlace = wholePlace(raw['game_place']);
      final total = wholeCount(raw['total']);
      final place = wholePlace(raw['place']);
      if (points != null &&
          points <= 3 &&
          gamePlace != null &&
          total != null &&
          place != null) {
        return CupResult.counted(
          points: points,
          gamePlace: gamePlace,
          total: total,
          place: place,
        );
      }
    }
  }
  throw const FormatException('Invalid cup result');
}
