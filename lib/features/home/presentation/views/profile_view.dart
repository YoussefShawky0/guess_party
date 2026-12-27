import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/avatar_change_flow.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/features/rewards/presentation/own_frame_builder.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/own_name_color_builder.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/features/store/presentation/avatar_sheet_dependencies.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'widgets/profile/guest_logout_dialog.dart';
import 'widgets/profile/profile_mini_stats.dart';
import 'widgets/profile/profile_row.dart';
import 'widgets/profile/profile_secure_card.dart';
import 'widgets/profile/profile_stage.dart';
import 'widgets/profile/profile_status.dart';

/// "Me" (أنا): avatar, friend code, numbers and the account rows. It reads
/// [HomeCubit], [BadgeSummaryCubit] and (optionally) [FriendsCubit] from the
/// shell.
class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    this.storeService = const DisabledStoreService(),
    this.trialService,
    this.analytics,
    this.appIcons,
  });

  /// Decides the Store row and which avatars may be picked.
  final StoreService storeService;

  /// The 24-hour avatar trial of this account. Null: the app-wide one.
  final AvatarTrialService? trialService;

  /// Null: the app-wide one.
  final AnalyticsService? analytics;

  /// Decides the App icon row. Null: the app-wide one, if there is one.
  final AppIconService? appIcons;

  @override
  State<ProfileView> createState() => _ProfileViewState();
}

class _ProfileViewState extends State<ProfileView> {
  StreamSubscription<StoreSnapshot>? _storeChanges;
  late final AvatarChangeFlow _avatarFlow = AvatarChangeFlow(
    storeService: widget.storeService,
    trial: widget.trialService ?? resolveAvatarTrialService(),
    analytics: widget.analytics ?? resolveAnalyticsService(),
  );

  @override
  void initState() {
    super.initState();
    _storeChanges = widget.storeService.changes.listen((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _storeChanges?.cancel();
    super.dispose();
  }

  bool _loggingOut = false;

  /// Signing out waits for the network: a second tap must not start it again.
  Future<void> _logoutOnce(UserInfo user, HomeCubit homeCubit) async {
    if (_loggingOut) return;
    _loggingOut = true;
    try {
      await _logout(user, homeCubit);
    } finally {
      _loggingOut = false;
    }
  }

  Future<void> _secureAccount() => context.push<void>(AppRoutes.accountUpgrade);

  /// Signing out takes the player to the sign-in screen by itself (the app's
  /// auth coordinator reacts to the session), from any page.
  Future<void> _logout(UserInfo user, HomeCubit homeCubit) async {
    // Already signed out, but this page has not been rebuilt yet.
    if (homeCubit.state is! HomeLoaded) return;
    final badges = context.read<BadgeSummaryCubit>();
    if (user.isAnonymous) {
      final choice = await showGuestLogoutDialog(context);
      if (!mounted) return;
      switch (choice) {
        case GuestLogoutChoice.secure:
          unawaited(_secureAccount());
          return;
        case null:
          return;
        case GuestLogoutChoice.logOut:
          break;
      }
    }
    await homeCubit.signOutUser();
    // Forget the cached trophy count of the user who just left.
    if (homeCubit.state is HomeSignedOut) unawaited(badges.clear());
  }

  /// Null when the app has none, which hides the row.
  AppIconService? get _appIcons =>
      widget.appIcons ??
      (sl.isRegistered<AppIconService>() ? sl<AppIconService>() : null);

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final homeCubit = context.read<HomeCubit>();

    return Scaffold(
      backgroundColor: colors.background,
      body: BlocBuilder<HomeCubit, HomeState>(
        builder: (context, state) {
          if (state is HomeLoaded) {
            return _buildPage(context, state.userInfo, homeCubit);
          }
          return ProfileStatus(
            message: state is HomeError
                ? context.l10n.errorWithMessage(
                    localizedErrorMessage(context.l10n, state.code),
                  )
                : null,
          );
        },
      ),
    );
  }

  /// The month road and the album, next to the frames. Hidden until the
  /// server has answered for seasons, and always when it cannot.
  Widget _seasonRows(BuildContext context, GoRouter router) {
    final season = context.read<SeasonCubit?>();
    if (season == null) return const SizedBox.shrink();
    final l10n = context.l10n;
    return BlocBuilder<SeasonCubit, SeasonState>(
      bloc: season,
      buildWhen: (before, now) => before.isAvailable != now.isAvailable,
      builder: (context, state) => !state.isAvailable
          ? const SizedBox.shrink()
          : Column(
              children: [
                ProfileRow(
                  key: const Key('profile-road'),
                  feature: GameFeature.flag,
                  label: l10n.seasonRoadTitle,
                  onTap: () => router.push<void>(AppRoutes.road),
                ),
                ProfileRow(
                  key: const Key('profile-album'),
                  feature: GameFeature.cup,
                  label: l10n.seasonAlbumTitle,
                  onTap: () => router.push<void>(AppRoutes.album),
                ),
              ],
            ),
    );
  }

  Widget _buildPage(BuildContext context, UserInfo user, HomeCubit homeCubit) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final gap = SizedBox(height: tokens.spacing.lg);
    final router = GoRouter.of(context);
    // Friends are an extra: no provider or a failing load means no code.
    final friends = context.read<FriendsCubit?>();

    Widget stage(String? code) => OwnFrameBuilder(
      builder: (context, frame) => OwnNameColorBuilder(
        builder: (context, nameColor) => ProfileStage(
          userInfo: user,
          friendCode: code,
          frameId: frame,
          nameColor: nameColor,
          onEditAvatar: () =>
              unawaited(_avatarFlow.pick(context, homeCubit, user)),
        ),
      ),
    );

    return SingleChildScrollView(
      controller: ShellTab.scrollOf(context, HomeTab.me),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (friends == null)
            stage(null)
          else
            BlocBuilder<FriendsCubit, FriendsState>(
              bloc: friends,
              builder: (context, state) => stage(
                state.loadError == null ? state.overview?.myFriendCode : null,
              ),
            ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BlocBuilder<BadgeSummaryCubit, BadgeSummary?>(
                        builder: (context, summary) => summary == null
                            ? const SizedBox.shrink()
                            : Padding(
                                padding: EdgeInsets.only(
                                  bottom: tokens.spacing.lg,
                                ),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    KeyedSubtree(
                                      key: const Key('profile-mini-stats'),
                                      child: ProfileMiniStats(summary: summary),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      l10n.profileWinsOnlineNote,
                                      key: const Key('profile-wins-note'),
                                      textAlign: TextAlign.center,
                                      style: softText(context),
                                    ),
                                  ],
                                ),
                              ),
                      ),
                      if (user.canSecure) ...[
                        ProfileSecureCard(
                          onTap: () => unawaited(_secureAccount()),
                        ),
                        gap,
                      ],
                      ProfileRow(
                        key: const Key('profile-badges'),
                        feature: GameFeature.medal,
                        showDivider: false,
                        label: l10n.profileBadges,
                        onTap: () =>
                            router.push<void>('${AppRoutes.stats}?show=badges'),
                      ),
                      ProfileRow(
                        key: const Key('profile-frames'),
                        feature: GameFeature.frame,
                        label: l10n.framesTitle,
                        onTap: () => router.push<void>(AppRoutes.frames),
                      ),
                      if (_appIcons case final icons? when icons.isSupported)
                        ProfileRow(
                          key: const Key('profile-app-icon'),
                          feature: GameFeature.mask,
                          label: l10n.appIconTitle,
                          onTap: () => router.push<void>(AppRoutes.appIcon),
                        ),
                      _seasonRows(context, router),
                      ProfileRow(
                        key: const Key('profile-stats'),
                        feature: GameFeature.stats,
                        label: l10n.statsTitle,
                        onTap: () => router.push<void>(AppRoutes.stats),
                      ),
                      if (widget.storeService.current.isStoreVisible) ...[
                        ProfileRow(
                          key: const Key('profile-store'),
                          feature: GameFeature.store,
                          label: l10n.storeTitle,
                          onTap: () => router.push<void>(
                            AppRoutes.store,
                            extra: StoreSource.profile,
                          ),
                        ),
                      ],
                      ProfileRow(
                        key: const Key('profile-settings'),
                        feature: GameFeature.settings,
                        label: l10n.settings,
                        onTap: () => router.push<void>(AppRoutes.settings),
                      ),
                      ProfileRow(
                        key: const Key('profile-logout'),
                        feature: GameFeature.door,
                        label: l10n.logout,
                        danger: true,
                        onTap: () => unawaited(_logoutOnce(user, homeCubit)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
