import 'package:guess_party/features/cups/data/models/cup_json.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/shared/design/frame_id.dart';

class CupMemberModel extends CupMember {
  const CupMemberModel._({
    required super.id,
    required super.displayName,
    required super.avatarId,
    required super.frameId,
    required super.isMe,
    required super.active,
    required super.played,
    required super.points,
    required super.place,
    required super.champion,
  });

  factory CupMemberModel.fromJson(Object? json) {
    if (json is Map) {
      final id = filledText(json['id']);
      final name = json['display_name'];
      final avatar = json['avatar_id'];
      final isMe = json['is_me'];
      final active = json['active'];
      final played = wholeCount(json['played']);
      final points = wholeCount(json['points']);
      final rawPlace = json['place'];
      final place = wholePlace(rawPlace);
      final champion = json['champion'];
      if (id != null &&
          // A deleted account has neither a name nor an avatar.
          (name == null || filledText(name) != null) &&
          (avatar == null || avatar is String) &&
          isMe is bool &&
          active is bool &&
          played != null &&
          points != null &&
          (rawPlace == null || place != null) &&
          champion is bool) {
        return CupMemberModel._(
          id: id,
          displayName: name as String?,
          avatarId: avatar as String?,
          frameId: FrameId.fromId(switch (json['frame_id']) {
            final String id => id,
            _ => null,
          }),
          isMe: isMe,
          active: active,
          played: played,
          points: points,
          place: place,
          champion: champion,
        );
      }
    }
    throw const FormatException('Invalid cup member');
  }
}

class CupDetailModel extends CupDetail {
  const CupDetailModel._({
    required super.id,
    required super.name,
    required super.code,
    required super.endsIn,
    required super.games,
    required super.members,
  });

  /// One malformed member rejects the whole cup: standings with a missing
  /// line would not be true.
  factory CupDetailModel.fromJson(Object? json) {
    if (json is Map) {
      final id = filledText(json['id']);
      final name = filledText(json['name']);
      final code = filledText(json['code']);
      final seconds = wholeCount(json['ends_in_seconds']);
      final games = wholeCount(json['games']);
      final members = json['members'];
      if (id != null &&
          name != null &&
          code != null &&
          seconds != null &&
          games != null &&
          members is List) {
        return CupDetailModel._(
          id: id,
          name: name,
          code: code,
          endsIn: Duration(seconds: seconds),
          games: games,
          members: List.unmodifiable([
            for (final row in members) CupMemberModel.fromJson(row),
          ]),
        );
      }
    }
    throw const FormatException('Invalid cup');
  }
}
