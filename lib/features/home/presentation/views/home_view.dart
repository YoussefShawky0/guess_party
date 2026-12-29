import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';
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
import 'package:in_app_update/in_app_update.dart';

import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import '../shell/shell_tab.dart';
import 'widgets/home_action_buttons.dart';
import 'widgets/home_avatar_honesty.dart';
import 'widgets/home_now/home_now_card.dart';
import 'widgets/home_scene_chips.dart';
import 'widgets/settings/how_to_play_dialog.dart';

class HomeView extends StatefulWidget {
  const HomeView({
    required this.config,
    this.storeService = const DisabledStoreService(),
    this.trialService,
    this.analytics,
    this.checkForUpdate = UpdateService.checkForUpdate,
    super.key,
  });

  final AppConfig config;

  /// Decides the Store row, which avatars may be picked, and the refund repair.
  final StoreService storeService;

  /// The 24-hour avatar trial of this account. Null: the app-wide one.
  final AvatarTrialService? trialService;

  /// Null: the app-wide one.
  final AnalyticsService? analytics;

  final Future<AppUpdateInfo?> Function(AppConfig) checkForUpdate;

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

  bool _updateWaiting = false;

  @override
  void initState() {
    super.initState();
    _checkForUpdates();
  }

  // Check for app updates using the UpdateService
  Future<void> _checkForUpdates() async {
    // Wait a bit for the UI to settle
    await Future.delayed(const Duration(seconds: 2));

    final updateInfo = await widget.checkForUpdate(widget.config);

    if (!mounted) return;

    if (updateInfo?.updateAvailability == UpdateAvailability.updateAvailable &&
        updateInfo!.flexibleUpdateAllowed) {
      _updateWaiting = true;
      _offerUpdate();
    }
  }

  // The check can end at any time: only a visible Home may be interrupted, so
  // otherwise the offer waits until Home is in front again.
  void _offerUpdate() {
    if (!_updateWaiting || !ShellTab.of(context, HomeTab.play)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_updateWaiting || !ShellTab.of(context, HomeTab.play)) {
        return;
      }
      _updateWaiting = false;
      _showUpdateDialog();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _offerUpdate();
  }

  // Show a dialog prompting the user to update the app
  void _showUpdateDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => GameDialog(
        icon: Icon(
          Icons.system_update_rounded,
          color: AppColors.primary,
          size: 28,
        ),
        title: context.l10n.updateAvailable,
        message: context.l10n.updateAvailableMessage,
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.of(context).textMuted,
            ),
            child: Text(context.l10n.later),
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
        builder: (context, state) => Stack(
          fit: StackFit.expand,
          children: [
            Visibility(
              visible: state is! HomeError,
              maintainState: true,
              child: _play(context, ready: state is HomeLoaded),
            ),
            if (state case HomeError(:final code))
              Center(
                child: Text(
                  context.l10n.errorWithMessage(
                    localizedErrorMessage(context.l10n, code),
                  ),
                  style: Theme.of(
                    context,
                  ).textTheme.labelLarge!.copyWith(color: AppColors.error),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _play(BuildContext context, {required bool ready}) {
    final l10n = context.l10n;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: CustomScrollView(
        controller: ShellTab.scrollOf(context, HomeTab.play),
        slivers: [
          // The scene fills the screen; only when nothing fits does it scroll.
          SliverFillRemaining(
            hasScrollBody: false,
            child: CrewScene(
              ready: ready,
              topInset: MediaQuery.viewPaddingOf(context).top,
              trailing: HomeSettingsChip(
                key: const Key('home-settings-button'),
                label: l10n.settings,
                onTap: () => context.push(AppRoutes.settings),
              ),
              footer: HomeActionButtons(
                link: HomeHowToLink(
                  key: const Key('home-how-to-play-button'),
                  label: l10n.howToPlay,
                  onTap: () => showHowToPlayDialog(context: context),
                ),
                card: ready
                    ? HomeNowCard(
                        onOpenArena: () => context.go(AppRoutes.arena),
                        onOpenCup: (id) => context.push(AppRoutes.cup(id)),
                        onJoined: (id) {
                          if (context.mounted) {
                            context.go(AppRoutes.roomWaiting(id));
                          }
                        },
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
