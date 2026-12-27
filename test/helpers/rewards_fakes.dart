import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/domain/repositories/rewards_repository.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The server's "now" in every snapshot below.
final rewardsNow = DateTime.utc(2027, 1, 8, 12);

class FixedUser implements CurrentUserSource {
  FixedUser([this.currentUserId = 'u1']);

  @override
  String? currentUserId;

  @override
  Stream<String?> get userIdChanges => const Stream.empty();
}

/// What the server says. Missing RPCs are `RewardsFailure(null)`.
RewardsSnapshot rewardsSnapshot({
  FrameId frame = FrameId.plain,
  int games = 18,
  bool laurel = false,
  int weeks = 2,
  bool moon = false,
  int flameStreak = 1,
  DateTime? flameExpires,
  bool flameEquipped = false,
  String? avatarId = 'a07',
}) {
  RewardItem owned(RewardId id, int target) => RewardItem(
    id: id,
    owned: true,
    progress: target,
    target: target,
    earnedAt: rewardsNow.subtract(const Duration(days: 1)),
  );
  return RewardsSnapshot(
    serverNow: rewardsNow,
    frameId: frame,
    avatarId: flameEquipped ? 'a49' : avatarId,
    fallbackAvatarId: null,
    flameEquipped: flameEquipped,
    items: [
      const RewardItem(id: RewardId.plain, owned: true, progress: 0, target: 0),
      if (laurel)
        owned(RewardId.laurel, 30)
      else
        RewardItem(
          id: RewardId.laurel,
          owned: false,
          progress: games,
          target: 30,
        ),
      if (moon)
        owned(RewardId.moon, 4)
      else
        RewardItem(id: RewardId.moon, owned: false, progress: weeks, target: 4),
      const RewardItem(
        id: RewardId.crown,
        owned: false,
        progress: 0,
        target: 0,
      ),
      const RewardItem(id: RewardId.ice, owned: false, progress: 0, target: 0),
      const RewardItem(
        id: RewardId.flowers,
        owned: false,
        progress: 0,
        target: 0,
      ),
      RewardItem(
        id: RewardId.a49,
        owned: flameExpires != null && flameExpires.isAfter(rewardsNow),
        progress: flameExpires == null ? flameStreak : 2,
        target: 2,
        earnedAt: flameExpires?.subtract(const Duration(days: 15)),
        expiresAt: flameExpires,
      ),
    ],
  );
}

/// A server that answers from [read] and, for saves, from [save] (or [read]).
class FakeRewardsRepository implements RewardsRepository {
  FakeRewardsRepository(this.read);

  /// Always answers with [snapshot].
  FakeRewardsRepository.answering(RewardsSnapshot snapshot)
    : read = (() async => Right(snapshot));

  ResultFuture<RewardsSnapshot> Function() read;
  ResultFuture<RewardsSnapshot> Function()? save;
  int reads = 0;
  final frames = <FrameId>[];
  final flames = <bool>[];

  /// The deployment has not got the functions yet.
  static ResultFuture<RewardsSnapshot> missing() async =>
      const Left(RewardsFailure(null));

  @override
  ResultFuture<RewardsSnapshot> getMyRewards() {
    reads++;
    return read();
  }

  @override
  ResultFuture<RewardsSnapshot> setMyFrame(FrameId frameId) {
    frames.add(frameId);
    return (save ?? read)();
  }

  @override
  ResultFuture<RewardsSnapshot> setMyFlame(
    bool enabled, {
    String? fallbackAvatarId,
  }) {
    flames.add(enabled);
    return (save ?? read)();
  }
}

/// A Cubit that has finished its first read.
Future<RewardsCubit> loadedRewards(FakeRewardsRepository repository) async {
  // The Cubit reads the device preferences; without a mock that never ends.
  SharedPreferences.setMockInitialValues({});
  final cubit = RewardsCubit(repository: repository, users: FixedUser());
  await cubit.refresh();
  return cubit;
}
