import 'package:dartz/dartz.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/entities/rewards_snapshot.dart';
import '../../domain/repositories/rewards_repository.dart';
import '../models/rewards_snapshot_model.dart';

class RewardsRepositoryImpl implements RewardsRepository {
  const RewardsRepositoryImpl({required SupabaseClient client})
    : _client = client;

  final SupabaseClient _client;

  @override
  ResultFuture<RewardsSnapshot> getMyRewards() => _rpc('get_my_rewards');

  @override
  ResultFuture<RewardsSnapshot> setMyFrame(FrameId frameId) =>
      _rpc('set_my_frame', {'p_frame_id': frameId.name});

  @override
  ResultFuture<RewardsSnapshot> setMyFlame(
    bool enabled, {
    String? fallbackAvatarId,
  }) => _rpc('set_my_flame', {
    'p_enabled': enabled,
    if (fallbackAvatarId != null) 'p_fallback_avatar_id': fallbackAvatarId,
  });

  Future<Either<RewardsFailure, RewardsSnapshot>> _rpc(
    String name, [
    Map<String, dynamic>? params,
  ]) async {
    try {
      final json = await _client.rpc<Map<String, dynamic>>(
        name,
        params: params,
      );
      return Right(RewardsSnapshotModel.fromJson(json));
    } on PostgrestException catch (error) {
      if (error.code == 'PGRST202' ||
          (error.code == '42883' && error.message.contains('public.$name('))) {
        return const Left(RewardsFailure(null));
      }
      const codes = {
        'AUTH_REQUIRED',
        'INVALID_FRAME',
        'FRAME_LOCKED',
        'FLAME_LOCKED',
        'INVALID_FALLBACK_AVATAR',
      };
      return Left(
        RewardsFailure(
          codes.contains(error.message) ? error.message : 'REWARDS_UNAVAILABLE',
        ),
      );
    } catch (_) {
      return const Left(RewardsFailure('REWARDS_UNAVAILABLE'));
    }
  }
}
