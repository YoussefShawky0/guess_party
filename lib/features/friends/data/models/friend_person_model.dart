import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/shared/design/frame_id.dart';

class FriendPersonModel extends FriendPerson {
  const FriendPersonModel._({
    required super.userId,
    required super.displayName,
    required super.avatarId,
    required super.frameId,
  });

  factory FriendPersonModel.fromJson(Object? json) {
    if (json case {
      'user_id': final String userId,
      'display_name': final String displayName,
      'avatar_id': final String? avatarId,
    } when userId.trim().isNotEmpty && displayName.trim().isNotEmpty) {
      return FriendPersonModel._(
        userId: userId,
        displayName: displayName,
        avatarId: avatarId,
        frameId: FrameId.fromId(switch ((json as Map)['frame_id']) {
          final String id => id,
          _ => null,
        }),
      );
    }
    throw const FormatException('Invalid friend person');
  }

  static FriendPersonModel? tryFromJson(Object? json) {
    try {
      return FriendPersonModel.fromJson(json);
    } on FormatException {
      return null;
    }
  }
}
