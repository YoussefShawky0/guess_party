import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_sheet.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';

/// Changing the profile avatar: the picker, the sheet of a locked avatar, the
/// store, buying and the 24 h trial. Used by the Me page and by Home's
/// "trial over" line, so the guards live in one place.
///
/// Every method checks `context.mounted` after each await.
class AvatarChangeFlow {
  const AvatarChangeFlow({
    required this.storeService,
    required this.trial,
    required this.analytics,
  });

  final StoreService storeService;
  final AvatarTrialService trial;
  final AnalyticsService analytics;

  /// The picker for [user], then what the player chose.
  Future<void> pick(
    BuildContext context,
    HomeCubit homeCubit,
    UserInfo user,
  ) async {
    // Read now, so a pack bought a minute ago is usable.
    final snapshot = storeService.current;
    final trialNow = trial.current;
    final trialId = trialNow.active?.avatarId;
    final picked = await showAvatarPicker(
      context,
      selectedId: AvatarCatalog.resolve(user.avatarId, seed: user.id),
      // Owned avatars and the running trial are usable.
      canUse: (id) => snapshot.canUseAvatar(id) || trialNow.isActive(id),
      storeAvailable: snapshot.availability != StoreAvailability.unavailable,
      trialId: trialId != null && !snapshot.canUseAvatar(trialId)
          ? trialId
          : null,
    );
    if (!context.mounted || picked == null) return;
    switch (picked) {
      case AvatarPickerLocked(:final id):
        await openLocked(context, homeCubit, id);
      case AvatarPicked(:final id):
        if (id == user.avatarId) return;
        await homeCubit.changeAvatar(id);
    }
  }

  /// The sheet for a locked avatar, after the picker (or the "trial over"
  /// line) asked for it. Afterwards: the store, or the avatar if it became
  /// usable and nothing changed meanwhile.
  Future<void> openLocked(
    BuildContext context,
    HomeCubit homeCubit,
    String avatarId,
  ) async {
    final router = GoRouter.of(context);
    final opened = homeCubit.state;
    if (opened is! HomeLoaded) return;
    final accountId = opened.userInfo.id;
    final avatarAtOpen = opened.userInfo.avatarId;

    final outcome = await showLockedAvatarSheet(
      context,
      avatarId: avatarId,
      storeService: storeService,
      analytics: analytics,
      trialService: trial,
    );
    if (!context.mounted || outcome == null) return;

    switch (outcome) {
      case LockedAvatarOutcome.openStore:
        unawaited(
          router.push<void>(AppRoutes.store, extra: StoreSource.avatarPicker),
        );
      case LockedAvatarOutcome.usable:
        final state = homeCubit.state;
        // Same account, and the profile avatar is still what it was.
        if (state is! HomeLoaded ||
            state.userInfo.id != accountId ||
            state.userInfo.avatarId != avatarAtOpen) {
          return;
        }
        if (!storeService.current.canUseAvatar(avatarId) &&
            !trial.current.isActive(avatarId)) {
          return;
        }
        await homeCubit.changeAvatar(avatarId);
    }
  }
}
