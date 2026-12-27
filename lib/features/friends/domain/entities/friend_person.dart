import 'package:equatable/equatable.dart';
import 'package:guess_party/shared/design/frame_id.dart';

/// Another account as friends screens show it. Never carries a friend code.
class FriendPerson extends Equatable {
  final String userId;
  final String displayName;

  /// Catalog id; null when none was chosen.
  final String? avatarId;
  final FrameId frameId;

  const FriendPerson({
    required this.userId,
    required this.displayName,
    this.avatarId,
    this.frameId = FrameId.plain,
  });

  @override
  List<Object?> get props => [userId, displayName, avatarId, frameId];
}
