import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/services/update_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:in_app_update/in_app_update.dart';

import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../shell/shell_tab.dart';
import 'widgets/home_action_buttons.dart';
import 'widgets/home_avatar_honesty.dart';
import 'widgets/home_now/home_now_card.dart';
import 'widgets/settings/how_to_play_dialog.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    required this.config,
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

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView>
    with WidgetsBindingObserver, HomeAvatarHonesty<HomeView> {
  @override
  StoreService get avatarStore => widget.storeService;

  @override
  AvatarTrialService? get avatarTrial => widget.trialService;

  @override
  AnalyticsService? get avatarAnalytics => widget.analytics;

  @override
  void initState() {
    super.initState();
    _checkForUpdates();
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

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: BlocConsumer<HomeCubit, HomeState>(
        listener: (_, state) {
          if (state is HomeLoaded) reconcileAvatar();
        },
        builder: (context, state) => switch (state) {
          HomeLoaded() => _play(context),
          HomeError(:final code) => Center(
            child: Text(
              context.l10n.errorWithMessage(
                localizedErrorMessage(context.l10n, code),
              ),
              style: Theme.of(
                context,
              ).textTheme.labelLarge!.copyWith(color: AppColors.error),
            ),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }

  Widget _play(BuildContext context) {
    final l10n = context.l10n;
    final height = MediaQuery.sizeOf(context).height;
    return CustomScrollView(
      controller: ShellTab.scrollOf(context, HomeTab.play),
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle.light,
                child: CrewScene(
                  // Edge to edge, except on short screens: both buttons must show.
                  maxHeight: height * (height < 700 ? .45 : .54),
                  topInset: MediaQuery.viewPaddingOf(context).top,
                  trailing: IconButton(
                    key: const Key('home-settings-button'),
                    tooltip: l10n.settings,
                    constraints: const BoxConstraints.tightFor(
                      width: 44,
                      height: 44,
                    ),
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(44),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: Colors.black.withValues(alpha: .27),
                    ),
                    onPressed: () => context.push(AppRoutes.settings),
                    icon: const FeatureIcon(GameFeature.settings, size: 28),
                  ),
                ),
              ),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: SafeArea(
                    top: false,
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
                      child: HomeActionButtons(
                        card: HomeNowCard(
                          onOpenArena: () => context.go(AppRoutes.arena),
                          onOpenCup: (id) => context.push(AppRoutes.cup(id)),
                          onJoined: (id) {
                            if (context.mounted) {
                              context.go(AppRoutes.roomWaiting(id));
                            }
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        // In the middle of whatever room is left above the bar.
        SliverFillRemaining(
          hasScrollBody: false,
          child: Center(
            child: TextButton(
              key: const Key('home-how-to-play-button'),
              onPressed: () => showHowToPlayDialog(context: context),
              style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
              child: Text(
                l10n.howToPlay,
                style: softText(
                  context,
                  size: 15,
                  weight: 600,
                  color: AppColors.of(context).textSecondary,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
