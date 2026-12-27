import 'package:equatable/equatable.dart';
import 'package:guess_party/shared/design/frame_id.dart';

enum RewardId { plain, laurel, moon, crown, ice, flowers, a49 }

class RewardItem extends Equatable {
  const RewardItem({
    required this.id,
    required this.owned,
    required this.progress,
    required this.target,
    this.earnedAt,
    this.expiresAt,
  });

  final RewardId id;
  final bool owned;
  final int progress;
  final int target;
  final DateTime? earnedAt;
  final DateTime? expiresAt;

  @override
  List<Object?> get props => [id, owned, progress, target, earnedAt, expiresAt];
}

class RewardsSnapshot extends Equatable {
  const RewardsSnapshot({
    required this.serverNow,
    required this.frameId,
    required this.avatarId,
    required this.fallbackAvatarId,
    required this.flameEquipped,
    required this.items,
  });

  final DateTime serverNow;
  final FrameId frameId;
  final String? avatarId;
  final String? fallbackAvatarId;
  final bool flameEquipped;
  final List<RewardItem> items;

  RewardItem? item(RewardId id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  List<Object?> get props => [
    serverNow,
    frameId,
    avatarId,
    fallbackAvatarId,
    flameEquipped,
    items,
  ];
}
