import 'package:guess_party/shared/design/frame_id.dart';

import '../../domain/entities/rewards_snapshot.dart';

class RewardsSnapshotModel extends RewardsSnapshot {
  const RewardsSnapshotModel._({
    required super.serverNow,
    required super.frameId,
    required super.avatarId,
    required super.fallbackAvatarId,
    required super.flameEquipped,
    required super.items,
  });

  factory RewardsSnapshotModel.fromJson(Map<String, dynamic> json) {
    final items = [
      for (final row in json['items'] as List)
        _item(row as Map<String, dynamic>),
    ];
    if (items.length != RewardId.values.length ||
        items.map((item) => item.id).toSet().length != RewardId.values.length) {
      throw const FormatException('Incomplete rewards snapshot');
    }
    final frame = json['frame_id'];
    return RewardsSnapshotModel._(
      serverNow: DateTime.parse(json['server_now'] as String).toUtc(),
      frameId: FrameId.fromId(frame is String ? frame : null),
      avatarId: json['avatar_id'] as String?,
      fallbackAvatarId: json['fallback_avatar_id'] as String?,
      flameEquipped: json['flame_equipped'] as bool,
      items: List.unmodifiable(items),
    );
  }

  static RewardItem _item(Map<String, dynamic> json) => RewardItem(
    id: RewardId.values.byName(json['id'] as String),
    owned: json['owned'] as bool,
    progress: json['progress'] as int,
    target: json['target'] as int,
    earnedAt: _date(json['earned_at'] as String?),
    expiresAt: _date(json['expires_at'] as String?),
  );

  static DateTime? _date(String? raw) =>
      raw == null ? null : DateTime.parse(raw).toUtc();
}
