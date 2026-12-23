import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart'
    show StoreSource;
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/services/update_service.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/challenges/presentation/views/widgets/challenges_home_row.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/stats/data/shared_prefs_badge_summary_store.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/friend_invite_card.dart';
import 'widgets/guest_banner.dart';
import 'widgets/home_action_buttons.dart';
import 'widgets/home_hero.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/profile_sheet.dart';

enum _GuestLogoutChoice { secure, logOut }

class HomeView extends StatefulWidget {
  const HomeView({
    required this.config,
    this.bannerStore = const SharedPrefsBadgeSummaryStore(),
    this.storeService = const DisabledStoreService(),
    super.key,
  });

  final AppConfig config;

  /// Decides the Store row, which avatars may be picked, and the refund repair.
  final StoreService storeService;

  /// Remembers a dismissed "secure your account" banner, per user.
  final GuestBannerStore bannerStore;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  StreamSubscription<StoreSnapshot>? _storeChanges;

  /// The refund repair runs at most once per Home screen, whatever happens.
  bool _avatarRepairTried = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkForUpdates();
    _storeChanges = widget.storeService.changes.listen(
      (_) => _repairPaidAvatar(),
    );
  }

  @override
  void dispose() {
    _storeChanges?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  bool get _storeVisible {
    final snapshot = widget.storeService.current;
    return snapshot.availability != StoreAvailability.unavailable ||
        snapshot.owned.isNotEmpty;
  }

  /// Refund: once the store has *confirmed* the pack is not owned (never from
  /// the cache, never while still checking), a saved paid avatar goes back to
  /// the free default. Quiet: a failed save shows nothing.
  void _repairPaidAvatar() {
    if (_avatarRepairTried || !mounted) return;
    final snapshot = widget.storeService.current;
    if (snapshot.ownership != OwnershipStatus.confirmed) return;
    final homeCubit = _optional<HomeCubit>();
    final state = homeCubit?.state;
    if (homeCubit == null || state is! HomeLoaded) return;
    final user = state.userInfo;
    final saved = user.avatarId;
    if (saved == null ||
        !AvatarCatalog.isValid(saved) ||
        snapshot.canUseAvatar(saved)) {
      return;
    }
    _avatarRepairTried = true;
    _silently(
      () => homeCubit.changeAvatar(
        AvatarCatalog.defaultFor(user.id),
        quiet: true,
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reloadFriends(invites: true);
      _reloadChallenges();
    }
  }

  // ── Weekly challenges ────────────────────────────────────────────────────
  // Same rule as friends: whatever goes wrong, Home shows no row.

  void _reloadChallenges() {
    // Another screen is on top: it may be the one to announce what was earned.
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final challenges = _optional<ChallengesCubit>();
    if (challenges != null) _silently(challenges.load);
  }

  Future<void> _openChallenges() async {
    final router = GoRouter.of(context);
    await router.push<void>(AppRoutes.challenges);
    if (!mounted) return;
    _reloadChallenges();
  }

  Widget? _buildChallengesRow() {
    final cubit = _optional<ChallengesCubit>();
    if (cubit == null) return null;
    return ChallengesHomeRow(cubit: cubit, onOpen: _openChallenges);
  }

  // ── Friends ──────────────────────────────────────────────────────────────
  // Friends features must never affect Home: a missing provider, a failing
  // factory or a failing call all end up as "nothing extra on screen".

  T? _optional<T extends StateStreamableSource<Object?>>() {
    try {
      return context.read<T>();
    } catch (_) {
      return null;
    }
  }

  void _silently(Future<void> Function() call) {
    try {
      call().catchError((_) {});
    } catch (_) {
      // Stays silent: Home looks the same without friends.
    }
  }

  void _reloadFriends({required bool invites}) {
    final friends = _optional<FriendsCubit>();
    if (friends != null) _silently(friends.load);
    if (!invites) return;
    final inviteCubit = _optional<FriendInvitesCubit>();
    if (inviteCubit != null) _silently(inviteCubit.refresh);
  }

  Future<void> _openFriends() async {
    final router = GoRouter.of(context);
    await router.push<void>(AppRoutes.friends);
    if (!mounted) return;
    _reloadFriends(invites: false);
  }

  Future<void> _joinInvite(
    FriendInvitesCubit cubit,
    FriendRoomInvite invite,
  ) async {
    final result = await cubit.accept(invite);
    if (!mounted) return;
    result.fold(
      (failure) => ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, failure.code),
      ),
      (joined) => context.go(AppRoutes.roomWaiting(joined.roomId)),
    );
  }

  Widget _buildInviteCard() {
    final cubit = _optional<FriendInvitesCubit>();
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<FriendInvitesCubit, FriendInvitesState>(
      bloc: cubit,
      builder: (context, state) {
        if (state.invites.isEmpty) return const SizedBox.shrink();
        final invite = state.invites.first;
        final joiningId = state.joiningInviteId;
        return FriendInviteCard(
          key: ValueKey(invite.id),
          invite: invite,
          isJoining: joiningId == invite.id,
          disabled: joiningId != null && joiningId != invite.id,
          onJoin: () => _joinInvite(cubit, invite),
          onDecline: () => _silently(() => cubit.decline(invite)),
        );
      },
    );
  }

  Widget _buildTopBar(UserInfo? user, BadgeSummary? summary) {
    Widget bar(int pending, VoidCallback? onFriends) => HomeTopBar(
      userInfo: user,
      summary: summary,
      onProfile: () => _openProfile(user!, summary),
      onTrophy: () => context.push(AppRoutes.stats),
      onSettings: () => context.push(AppRoutes.settings),
      onFriends: onFriends,
      pendingFriendRequests: pending,
    );

    final friends = _optional<FriendsCubit>();
    if (friends == null) return bar(0, null);
    return BlocBuilder<FriendsCubit, FriendsState>(
      bloc: friends,
      builder: (context, state) => bar(state.pendingCount, _openFriends),
    );
  }

  // Check for app updates using the UpdateService
  Future<void> _checkForUpdates() async {
    // Wait a bit for the UI to settle
    await Future.delayed(const Duration(seconds: 2));

    final updateInfo = await UpdateService.checkForUpdate(widget.config);

    if (!mounted) return;

    if (updateInfo?.updateAvailability == UpdateAvailability.updateAvailable) {
      if (updateInfo!.flexibleUpdateAllowed) {
        _showUpdateDialog();
      }
    }
  }

  // Show a dialog prompting the user to update the app
  void _showUpdateDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.of(context).surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Icon(Icons.system_update, color: AppColors.primary, size: 28),
            const SizedBox(width: 12),
            Text(
              context.l10n.updateAvailable,
              style: TextStyle(color: AppColors.of(context).textPrimary),
            ),
          ],
        ),
        content: Text(
          context.l10n.updateAvailableMessage,
          style: TextStyle(
            color: AppColors.of(context).textSecondary,
            fontSize: 16,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              context.l10n.later,
              style: TextStyle(color: AppColors.of(context).textMuted),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              UpdateService.startFlexibleUpdate(widget.config);
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(context.l10n.update),
          ),
        ],
      ),
    );
  }

  Future<void> _openProfile(UserInfo user, BadgeSummary? summary) async {
    // Capture everything we need from this context before the first await.
    final homeCubit = context.read<HomeCubit>();
    final router = GoRouter.of(context);

    final action = await showProfileSheet(
      context: context,
      userInfo: user,
      summary: summary,
      showStore: _storeVisible,
    );
    if (!mounted || action == null) return;

    switch (action) {
      case ProfileAction.secureAccount:
        router.push(AppRoutes.accountUpgrade);
      case ProfileAction.stats:
        router.push(AppRoutes.stats);
      case ProfileAction.store:
        router.push(AppRoutes.store, extra: StoreSource.profile);
      case ProfileAction.logout:
        await _logout(user, homeCubit, router);
      case ProfileAction.changeAvatar:
        // Read now, so a pack bought a minute ago is usable.
        final snapshot = widget.storeService.current;
        final picked = await showAvatarPicker(
          context,
          selectedId: AvatarCatalog.resolve(user.avatarId, seed: user.id),
          canUse: snapshot.canUseAvatar,
          storeAvailable:
              snapshot.availability != StoreAvailability.unavailable,
        );
        if (!mounted || picked == null) return;
        switch (picked) {
          case AvatarPickerOpenStore():
            router.push(AppRoutes.store, extra: StoreSource.avatarPicker);
          case AvatarPicked(:final id):
            if (id == user.avatarId) return;
            await homeCubit.changeAvatar(id);
        }
    }
  }

  Future<void> _logout(
    UserInfo user,
    HomeCubit homeCubit,
    GoRouter router,
  ) async {
    if (!user.isAnonymous) {
      await homeCubit.signOutUser();
      return;
    }

    // A guest cannot get this account back: confirm first. Barrier tap and
    // back both cancel.
    final choice = await showDialog<_GuestLogoutChoice>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).surface,
        // Both choices live in the content column (not `actions`), so they
        // stack centered and full width instead of an end-aligned bar.
        contentPadding: const EdgeInsetsDirectional.fromSTEB(24, 24, 24, 12),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              dialogContext.l10n.guestLogoutWarning,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.of(dialogContext).textPrimary),
            ),
            const SizedBox(height: 20),
            GameButton(
              key: const Key('guest-logout-secure'),
              label: dialogContext.l10n.secureAccount,
              size: GameButtonSize.md,
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_GuestLogoutChoice.secure),
            ),
            const SizedBox(height: 4),
            TextButton(
              key: const Key('guest-logout-anyway'),
              onPressed: () =>
                  Navigator.of(dialogContext).pop(_GuestLogoutChoice.logOut),
              child: Text(dialogContext.l10n.logoutAnyway),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;

    switch (choice) {
      case _GuestLogoutChoice.secure:
        router.push(AppRoutes.accountUpgrade);
      case _GuestLogoutChoice.logOut:
        await homeCubit.signOutUser();
      case null:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: BlocListener<HomeCubit, HomeState>(
        listener: (context, state) {
          // Forget the cached trophy count of the user who just left.
          if (state is HomeSignedOut) {
            context.read<BadgeSummaryCubit>().clear();
          }
          if (state is HomeLoaded) _repairPaidAvatar();
          if (state is HomeLoaded && state.avatarSaveFailed) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(context.l10n.avatarSaveFailed)),
              );
          }
        },
        child: AnimatedGameBackground(
          child: SafeArea(
            child: BlocBuilder<BadgeSummaryCubit, BadgeSummary?>(
              builder: (context, summary) => BlocBuilder<HomeCubit, HomeState>(
                builder: (context, state) {
                  final user = state is HomeLoaded ? state.userInfo : null;
                  return Column(
                    children: [
                      _buildTopBar(user, summary),
                      Expanded(
                        child: _buildBody(
                          context,
                          state,
                          summary,
                          isTablet,
                          size,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    HomeState state,
    BadgeSummary? summary,
    bool isTablet,
    Size size,
  ) {
    if (state is HomeLoading) {
      return Center(child: CircularProgressIndicator(color: AppColors.primary));
    }

    if (state is HomeError) {
      return Center(
        child: Text(
          context.l10n.errorWithMessage(
            localizedErrorMessage(context.l10n, state.code),
          ),
          style: TextStyle(color: AppColors.error),
        ),
      );
    }

    if (state is HomeLoaded) {
      final user = state.userInfo;
      final showBanner =
          (user.isAnonymous || user.isLegacyAccount) &&
          summary != null &&
          summary.gamesPlayed > 0;
      final horizontal = isTablet ? size.width * 0.15 : 24.0;
      // Fill the screen: the banner sits under the top bar, the hero takes
      // the free space in the middle, and the buttons stay low within thumb
      // reach. On short screens (or large text) it scrolls instead.
      return LayoutBuilder(
        builder: (context, constraints) => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 24),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: math.max(0, constraints.maxHeight - 40),
            ),
            child: IntrinsicHeight(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildInviteCard(),
                      if (showBanner)
                        GuestBanner(userId: user.id, store: widget.bannerStore),
                      // 3:2 keeps the hero a little closer to the buttons
                      // than to the top bar on tall phones.
                      const Spacer(flex: 3),
                      SizedBox(height: isTablet ? 24 : 16),
                      HomeHero(isTablet: isTablet),
                      SizedBox(height: isTablet ? 24 : 16),
                      const Spacer(flex: 2),
                      HomeActionButtons(
                        isTablet: isTablet,
                        extra: _buildChallengesRow(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }
}
