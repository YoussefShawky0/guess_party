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

  /// The same seat without its frame.
  Player withoutFrame() => Player(
    id: id,
    roomId: roomId,
    userId: userId,
    username: username,
    score: score,
    isHost: isHost,
    isOnline: isOnline,
    lastSeenAt: lastSeenAt,
    createdAt: createdAt,
    avatarId: avatarId,
  );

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

/// Shared-Device Mode: the other seats are not accounts, so only the seat of
/// the account owner may show a frame. Everything the shared screens draw
/// takes its seats from here.
List<Player> sharedDeviceSeats(List<Player> players, String? ownerId) => [
  for (final player in players)
    ownerId != null && player.userId == ownerId
        ? player
        : player.withoutFrame(),
];
