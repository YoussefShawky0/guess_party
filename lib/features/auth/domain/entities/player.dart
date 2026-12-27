import 'package:equatable/equatable.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/victory_move.dart';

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

  /// Both are frozen on the seat when the game starts. Online Mode only.
  final NameColor nameColor;
  final VictoryMove victoryMove;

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
    this.nameColor = NameColor.none,
    this.victoryMove = VictoryMove.none,
  });

  /// The same seat without its frame, name colour and victory dance.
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

  /// The same seat with its frame, but without name colour and dance.
  Player withoutExtras() => Player(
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
    frameId: frameId,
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
    nameColor,
    victoryMove,
  ];
}

/// Shared-Device Mode: the other seats are not accounts, so only the seat of
/// the account owner may show a frame, and no seat shows a name colour or a
/// victory dance. Everything the shared screens draw
/// takes its seats from here.
List<Player> sharedDeviceSeats(List<Player> players, String? ownerId) => [
  for (final player in players)
    ownerId != null && player.userId == ownerId
        ? player.withoutExtras()
        : player.withoutFrame(),
];
