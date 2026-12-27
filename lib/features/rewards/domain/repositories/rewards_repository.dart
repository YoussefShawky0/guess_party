import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/shared/design/frame_id.dart';

import '../entities/rewards_snapshot.dart';

abstract interface class RewardsRepository {
  ResultFuture<RewardsSnapshot> getMyRewards();
  ResultFuture<RewardsSnapshot> setMyFrame(FrameId frameId);
  ResultFuture<RewardsSnapshot> setMyFlame(
    bool enabled, {
    String? fallbackAvatarId,
  });
}

/// A missing RPC during rollout has no user-facing error code.
class RewardsFailure extends Failure {
  const RewardsFailure(this.errorCode) : super('Rewards request unavailable');

  final String? errorCode;

  @override
  List<Object> get props => [if (errorCode != null) errorCode!];
}
