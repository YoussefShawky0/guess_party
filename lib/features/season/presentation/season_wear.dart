import 'dart:async';

import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';

/// Puts the avatar [avatarId] on the picture of [userId], which already owns
/// it. [save] writes it to the account and says whether that worked; a Flame
/// picture in use gives way to it, the same as for any other avatar.
Future<bool> wearOwnedAvatar(
  String avatarId, {
  required String userId,
  required Future<bool> Function(String avatarId) save,
  RewardsCubit? rewards,
}) async {
  if (!await save(avatarId)) return false;
  await rewards?.rememberPermanentAvatar(userId, avatarId);
  if (rewards?.snapshotFor(userId)?.flameEquipped == true) {
    await rewards?.selectFlame(false, fallbackAvatarId: avatarId);
  }
  return true;
}
