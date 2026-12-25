import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/avatar_change_flow.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/features/store/presentation/avatar_sheet_dependencies.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

import 'widgets/profile/guest_logout_dialog.dart';
import 'widgets/profile/profile_mini_stats.dart';
import 'widgets/profile/profile_row.dart';
import 'widgets/profile/profile_secure_card.dart';
import 'widgets/profile/profile_stage.dart';
import 'widgets/profile/profile_status.dart';

/// "Me" (أنا): avatar, friend code, numbers and the account rows. It reads
/// [HomeCubit], [BadgeSummaryCubit] and (optionally) [FriendsCubit] from the
/// context: see `ProfileScope`.
class ProfileView extends StatefulWidget {
  const ProfileView({
    super.key,
    this.storeService = const DisabledStoreService(),
    this.trialService,
    this.analytics,
  });

  /// Decides the Store row and which avatars may be picked.
  final StoreService storeService;

  /// The 24-hour avatar trial of this account. Null: the app-wide one.
  final AvatarTrialService? trialService;

  /// Null: the app-wide one.
  final AnalyticsService? analytics;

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

  bool get _storeVisible {
    final snapshot = widget.storeService.current;
    return snapshot.availability != StoreAvailability.unavailable ||
        snapshot.owned.isNotEmpty;
  }

  /// Friends are an extra: no provider or a failing load means no code.
  FriendsCubit? _friendsCubit() {
    try {
      return context.read<FriendsCubit>();
    } catch (_) {
      return null;
    }
  }

  Future<void> _secureAccount(HomeCubit homeCubit) async {
    final router = GoRouter.of(context);
    await router.push<void>(AppRoutes.accountUpgrade);
    if (mounted) unawaited(homeCubit.refreshUserInfo());
  }

  /// Signing out takes the player to the sign-in screen by itself (the app's
  /// auth coordinator reacts to the session), from any page.
  Future<void> _logout(UserInfo user, HomeCubit homeCubit) async {
    final badges = context.read<BadgeSummaryCubit>();
    if (user.isAnonymous) {
      final choice = await showGuestLogoutDialog(context);
      if (!mounted) return;
      switch (choice) {
        case GuestLogoutChoice.secure:
          await _secureAccount(homeCubit);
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

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final homeCubit = context.read<HomeCubit>();

    return Scaffold(
      backgroundColor: colors.background,
      body: BlocListener<HomeCubit, HomeState>(
        listener: (context, state) {
          // Home stays quiet while this page is open, so it is said once, on
          // whatever screen is showing (the messenger belongs to the app).
          if (state is HomeLoaded && state.avatarSaveFailed) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(content: Text(context.l10n.avatarSaveFailed)),
              );
          }
        },
        child: BlocBuilder<HomeCubit, HomeState>(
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
      ),
    );
  }

  Widget _buildPage(BuildContext context, UserInfo user, HomeCubit homeCubit) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final gap = SizedBox(height: tokens.spacing.lg);
    final router = GoRouter.of(context);
    final friends = _friendsCubit();

    Widget stage(String? code) => ProfileStage(
      userInfo: user,
      friendCode: code,
      onEditAvatar: () => unawaited(_avatarFlow.pick(context, homeCubit, user)),
    );

    return SingleChildScrollView(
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
                  padding: EdgeInsets.all(tokens.spacing.xl),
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
                                child: KeyedSubtree(
                                  key: const Key('profile-mini-stats'),
                                  child: ProfileMiniStats(summary: summary),
                                ),
                              ),
                      ),
                      if (user.canSecure) ...[
                        ProfileSecureCard(
                          onTap: () => unawaited(_secureAccount(homeCubit)),
                        ),
                        gap,
                      ],
                      ProfileRow(
                        key: const Key('profile-stats'),
                        feature: GameFeature.stats,
                        label: l10n.statsTitle,
                        onTap: () => router.push<void>(AppRoutes.stats),
                      ),
                      if (_storeVisible) ...[
                        SizedBox(height: tokens.spacing.sm),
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
                      SizedBox(height: tokens.spacing.sm),
                      ProfileRow(
                        key: const Key('profile-settings'),
                        feature: GameFeature.settings,
                        label: l10n.settings,
                        onTap: () => router.push<void>(AppRoutes.settings),
                      ),
                      SizedBox(height: tokens.spacing.xl),
                      ProfileRow(
                        key: const Key('profile-logout'),
                        feature: GameFeature.door,
                        label: l10n.logout,
                        danger: true,
                        onTap: () => unawaited(_logout(user, homeCubit)),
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
