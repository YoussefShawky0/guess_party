import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/services/update_service.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/challenges/presentation/views/widgets/challenges_home_row.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/avatar_change_flow.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/stats/data/shared_prefs_badge_summary_store.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/features/store/presentation/avatar_sheet_dependencies.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/crew_scene.dart';

import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/friend_invite_card.dart';
import 'widgets/guest_banner.dart';
import 'widgets/home_action_buttons.dart';
import 'widgets/home_top_bar.dart';
import 'widgets/profile/profile_scope.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    required this.config,
    this.bannerStore = const SharedPrefsBadgeSummaryStore(),
    this.storeService = const DisabledStoreService(),
    this.trialService,
    this.analytics,
    super.key,
  });

  final AppConfig config;

  /// Decides the Store row, which avatars may be picked, and the refund repair.
  final StoreService storeService;

  /// The 24-hour avatar trial of this account. Null: the app-wide one.
  final AvatarTrialService? trialService;

  /// Null: the app-wide one.
  final AnalyticsService? analytics;

  /// Remembers a dismissed "secure your account" banner, per user.
  final GuestBannerStore bannerStore;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> with WidgetsBindingObserver {
  StreamSubscription<StoreSnapshot>? _storeChanges;
  StreamSubscription<AvatarTrialSnapshot>? _trialChanges;

  late final AvatarTrialService _trial =
      widget.trialService ?? resolveAvatarTrialService();
  late final AnalyticsService _analytics =
      widget.analytics ?? resolveAnalyticsService();
  late final AvatarChangeFlow _avatarFlow = AvatarChangeFlow(
    storeService: widget.storeService,
    trial: _trial,
    analytics: _analytics,
  );

  /// One avatar reset runs at a time.
  bool _reconciling = false;

  /// A failed reset is not retried until the app is resumed.
  bool _reconcileFailed = false;

  /// Home's route stops being covered: that is when a trial that ran out
  /// meanwhile is noticed.
  Animation<double>? _coveredBy;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkForUpdates();
    _storeChanges = widget.storeService.changes.listen(
      (_) => _reconcileAvatar(),
    );
    _trialChanges = _trial.changes.listen((_) => _reconcileAvatar());
    // A Home that opens on an already loaded profile has no new load to wait
    // for.
    WidgetsBinding.instance.addPostFrameCallback((_) => _reconcileAvatar());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.secondaryAnimation;
    if (animation != _coveredBy) {
      _coveredBy?.removeStatusListener(_onCoveredStatus);
      _coveredBy = animation?..addStatusListener(_onCoveredStatus);
    }
  }

  void _onCoveredStatus(AnimationStatus status) {
    switch (status) {
      case AnimationStatus.forward || AnimationStatus.completed:
        // Another screen (a room, a game) opens over Home: the line stays
        // behind, it is about Home's avatar.
        _closeTrialLine?.call();
        _closeTrialLine = null;
      case AnimationStatus.dismissed:
        _reconcileAvatar();
      case AnimationStatus.reverse:
        break;
    }
  }

  @override
  void dispose() {
    _storeChanges?.cancel();
    _trialChanges?.cancel();
    _coveredBy?.removeStatusListener(_onCoveredStatus);
    final closeLine = _closeTrialLine;
    if (closeLine != null) {
      // Not now: the tree is locked while Home is being removed.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        try {
          closeLine();
        } catch (_) {
          // The messenger is gone too: nothing left to close.
        }
      });
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Keeps the saved avatar honest. Runs on Home load, store change, trial
  /// change (which includes expiry), resume, and when Home is uncovered; only
  /// while Home is the current route, so never in a room or a game.
  ///
  /// Waits until the store has *confirmed* ownership (never from the cache,
  /// never while still checking) and the saved trials are loaded. Then: an
  /// owned avatar stays, the running trial's avatar stays, and any other paid
  /// avatar goes back to the free default, quietly. A reset that fails is
  /// tried again at the next resume only.
  void _reconcileAvatar() {
    if (!mounted || _reconciling || _reconcileFailed) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? true)) return;
    final store = widget.storeService.current;
    final trial = _trial.current;
    if (store.ownership != OwnershipStatus.confirmed || !trial.ready) return;
    final homeCubit = _optional<HomeCubit>();
    final state = homeCubit?.state;
    if (homeCubit == null || state is! HomeLoaded) return;
    // Never two saves at once: the player's own save is not overwritten.
    if (homeCubit.isSavingAvatar) return;
    final user = state.userInfo;
    final saved = user.avatarId;
    if (saved == null ||
        !AvatarCatalog.isValid(saved) ||
        store.canUseAvatar(saved) ||
        trial.isActive(saved)) {
      return;
    }
    _reconciling = true;
    unawaited(
      _resetAvatar(
        homeCubit,
        removed: saved,
        wasTried: trial.tried.contains(saved),
        defaultId: AvatarCatalog.defaultFor(user.id),
      ),
    );
  }

  Future<void> _resetAvatar(
    HomeCubit homeCubit, {
    required String removed,
    required bool wasTried,
    required String defaultId,
  }) async {
    var saved = false;
    try {
      saved = await homeCubit.changeAvatar(defaultId, quiet: true);
    } catch (_) {
      // Quiet: Home looks the same, the next resume tries again.
    }
    _reconciling = false;
    if (!mounted) return;
    if (!saved) {
      _reconcileFailed = true;
      return;
    }
    if (wasTried) _announceTrialOver(removed);
  }

  /// One quiet line, once: the 24 hours of [avatarId] are over.
  void _announceTrialOver(String avatarId) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final l10n = context.l10n;
    final product = StoreSnapshot.productForAvatar(avatarId);
    if (product != null) {
      _analytics.track(
        AvatarSheetEvent(step: AvatarSheetStep.trialEnded, product: product),
      );
    }
    messenger.hideCurrentSnackBar();
    final line = messenger.showSnackBar(
      SnackBar(
        key: const Key('trial-over-line'),
        content: Text(l10n.avatarTrialOver),
        action: SnackBarAction(
          label: l10n.avatarTrialOverAction,
          onPressed: () {
            // Never on top of another screen, least of all a game.
            if (mounted && (ModalRoute.of(context)?.isCurrent ?? true)) {
              _openLockedSheet(avatarId);
            }
          },
        ),
      ),
    );
    // The messenger belongs to the whole app: the line must not outlive Home
    // and follow the player into a room or a game.
    var open = true;
    unawaited(line.closed.then((_) => open = false));
    _closeTrialLine = () {
      if (open) line.close();
    };
  }

  VoidCallback? _closeTrialLine;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reconcileFailed = false;
      _reconcileAvatar();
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
    await router.push<void>(AppRoutes.arena);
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
      onProfile: () => unawaited(_openProfile()),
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

  /// The Me page, on top of Home. It works on Home's own cubits, so a new
  /// avatar or name shows here at once and a save is never raced by
  /// [_reconcileAvatar] (which waits until Home is uncovered).
  Future<void> _openProfile() async {
    final router = GoRouter.of(context);
    final cubits = ProfileCubits(
      home: context.read<HomeCubit>(),
      badges: context.read<BadgeSummaryCubit>(),
      friends: _optional<FriendsCubit>(),
    );
    _profileOpen = true;
    try {
      await router.push<void>(AppRoutes.profile, extra: cubits);
    } finally {
      _profileOpen = false;
    }
  }

  bool _profileOpen = false;

  /// The "trial over" line leads to the sheet of that avatar.
  void _openLockedSheet(String avatarId) {
    final homeCubit = _optional<HomeCubit>();
    if (homeCubit == null) return;
    unawaited(_avatarFlow.openLocked(context, homeCubit, avatarId));
  }

  void _refreshUserInfo() {
    if (mounted) unawaited(_optional<HomeCubit>()?.refreshUserInfo());
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: _buildScreen(size, isTablet),
    );
  }

  Widget _buildScreen(Size size, bool isTablet) {
    return BlocListener<HomeCubit, HomeState>(
      listener: (context, state) {
        if (state is HomeLoaded) _reconcileAvatar();
        // The Me page says it itself while it is open: once, not twice.
        if (state is HomeLoaded && state.avatarSaveFailed && !_profileOpen) {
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
          user.canSecure && summary != null && summary.gamesPlayed > 0;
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
                        GuestBanner(
                          userId: user.id,
                          store: widget.bannerStore,
                          onReturned: _refreshUserInfo,
                        ),
                      // 3:2 keeps the hero a little closer to the buttons
                      // than to the top bar on tall phones.
                      const Spacer(flex: 3),
                      SizedBox(height: isTablet ? 24 : 16),
                      const CrewScene(),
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
