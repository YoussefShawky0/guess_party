import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/auth/data/models/player_model.dart';
import 'package:guess_party/features/cups/data/models/cup_detail_model.dart';
import 'package:guess_party/features/friends/data/models/friend_person_model.dart';
import 'package:guess_party/features/rewards/data/models/rewards_snapshot_model.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/shared/design/frame_id.dart';

void main() {
  test('old, malformed and future frame payloads resolve to plain', () {
    const player = {'id': 'p', 'user_id': 'u', 'username': 'Player'};
    const friend = {
      'user_id': 'u',
      'display_name': 'Player',
      'avatar_id': null,
    };
    const member = {
      'id': 'm',
      'display_name': 'Player',
      'avatar_id': null,
      'is_me': true,
      'active': true,
      'played': 0,
      'points': 0,
      'place': null,
      'champion': false,
    };
    for (final value in [null, 1, 'spark']) {
      final fields = {if (value != null) 'frame_id': value};
      expect(
        PlayerModel.fromJson({...player, ...fields}).frameId,
        FrameId.plain,
      );
      expect(
        FriendPersonModel.fromJson({...friend, ...fields}).frameId,
        FrameId.plain,
      );
      expect(
        CupMemberModel.fromJson({...member, ...fields}).frameId,
        FrameId.plain,
      );
    }
    final framed = PlayerModel.fromJson({...player, 'frame_id': 'laurel'});
    expect(framed.toEntity().frameId, FrameId.laurel);
    expect(framed.toJson()['frame_id'], 'laurel');
    expect(framed, isNot(PlayerModel.fromJson(player)));
    final framedFriend = FriendPersonModel.fromJson({
      ...friend,
      'frame_id': 'moon',
    });
    expect(framedFriend.frameId, FrameId.moon);
    expect(framedFriend, isNot(FriendPersonModel.fromJson(friend)));
    final framedMember = CupMemberModel.fromJson({
      ...member,
      'frame_id': 'laurel',
    });
    expect(framedMember.frameId, FrameId.laurel);
    expect(framedMember, isNot(CupMemberModel.fromJson(member)));
  });

  test('snapshot preserves UTC award history and rejects missing items', () {
    final json = {
      'server_now': '2027-01-08T14:00:00+02:00',
      'frame_id': 'moon',
      'avatar_id': 'a07',
      'fallback_avatar_id': 'a07',
      'flame_equipped': false,
      'items': [
        for (final id in RewardId.values)
          {
            'id': id.name,
            'owned': id == RewardId.plain,
            'progress': 0,
            'target': id == RewardId.a49 ? 2 : 0,
            'earned_at': id == RewardId.a49 ? '2026-12-20T12:00:00Z' : null,
            'expires_at': id == RewardId.a49 ? '2027-01-04T12:00:00Z' : null,
          },
      ],
    };
    final snapshot = RewardsSnapshotModel.fromJson(json);
    expect(snapshot.serverNow, DateTime.utc(2027, 1, 8, 12));
    expect(snapshot.frameId, FrameId.moon);
    expect(snapshot.flameEquipped, isFalse);
    final flame = snapshot.item(RewardId.a49)!;
    expect(flame.owned, isFalse);
    expect(flame.earnedAt, DateTime.utc(2026, 12, 20, 12));
    expect(flame.expiresAt, DateTime.utc(2027, 1, 4, 12));
    expect(
      () => RewardsSnapshotModel.fromJson({...json, 'items': []}),
      throwsFormatException,
    );
  });
}
