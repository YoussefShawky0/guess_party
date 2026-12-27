import 'package:equatable/equatable.dart';
import 'package:guess_party/shared/design/frame_id.dart';

class Player extends Equatable {
  final String id;
  final String roomId;
  final String userId;
  final String username;
  final int score;
  final bool isHost;
  final bool isOnline;
  final DateTime? lastSeenAt;
  final DateTime? createdAt;

  /// Catalog id of the illustrated avatar; null when none was chosen.
  final String? avatarId;
  final FrameId frameId;

  const Player({
    required this.id,
    required this.roomId,
    required this.userId,
    required this.username,
    required this.score,
    required this.isHost,
    this.isOnline = true,
    this.lastSeenAt,
    this.createdAt,
    this.avatarId,
    this.frameId = FrameId.plain,
  });

  @override
  List<Object?> get props => [
    id,
    roomId,
    userId,
    username,
    score,
    isHost,
    isOnline,
    lastSeenAt,
    createdAt,
    avatarId,
    frameId,
  ];
}
