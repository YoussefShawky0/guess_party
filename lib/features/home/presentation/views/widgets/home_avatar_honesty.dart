import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/avatar_sheet_dependencies.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

import '../../avatar_change_flow.dart';
import '../../cubit/home_cubit.dart';
import '../../cubit/home_state.dart';
import '../../shell/shell_tab.dart';

mixin HomeAvatarHonesty<T extends StatefulWidget>
    on State<T>, WidgetsBindingObserver {
  StoreService get avatarStore;
  AvatarTrialService? get avatarTrial;
  AnalyticsService? get avatarAnalytics;

  late final _trial = avatarTrial ?? resolveAvatarTrialService();
  late final _analytics = avatarAnalytics ?? resolveAnalyticsService();
  late final _avatarFlow = AvatarChangeFlow(
    storeService: avatarStore,
    trial: _trial,
    analytics: _analytics,
  );

  StreamSubscription<StoreSnapshot>? _storeChanges;
  StreamSubscription<AvatarTrialSnapshot>? _trialChanges;
  bool _reconciling = false;
  bool _reconcileFailed = false;
  bool _playVisible = false;
  bool _shellVisible = false;
  String? _pendingTrialLine;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _storeChanges = avatarStore.changes.listen((_) => reconcileAvatar());
    _trialChanges = _trial.changes.listen((_) => reconcileAvatar());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final play = ShellTab.of(context, HomeTab.play);
    final shell = _isShellVisible;
    if (play == _playVisible && shell == _shellVisible) return;
    if (_playVisible && !play) _dismissTrialLine();
    _playVisible = play;
    _shellVisible = shell;
    if (shell) {
      WidgetsBinding.instance.addPostFrameCallback((_) => reconcileAvatar());
    }
  }

  /// The avatar shows on the Me tab and in the tab bar, so any tab counts.
  bool get _isShellVisible =>
      HomeTab.values.any((tab) => ShellTab.of(context, tab));

  @override
  void dispose() {
    _storeChanges?.cancel();
    _trialChanges?.cancel();
    _dismissTrialLine();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  void _dismissTrialLine() {
    final close = _closeTrialLine;
    _closeTrialLine = null;
    if (close != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => close());
    }
  }

  void _openLockedSheet(String avatarId) {
    final cubit = context.read<HomeCubit?>();
    if (cubit != null) {
      unawaited(_avatarFlow.openLocked(context, cubit, avatarId));
    }
  }

  /// Keeps the saved avatar honest. Runs on Home load, store change, trial
  /// change (which includes expiry), resume, and when the tabs are uncovered;
  /// never while another page (a game, for example) is on top.
  ///
  /// Waits until the store has *confirmed* ownership (never from the cache,
  /// never while still checking) and the saved trials are loaded. Then: an
  /// owned avatar stays, the running trial's avatar stays, and any other paid
  /// avatar goes back to the free default, quietly. A reset that fails is
  /// tried again at the next resume only.
  void reconcileAvatar() {
    if (!mounted || _reconciling || _reconcileFailed) return;
    if (!_isShellVisible) return;
    final pending = _pendingTrialLine;
    if (pending != null && ShellTab.of(context, HomeTab.play)) {
      _announceTrialOver(pending);
    }
    final store = avatarStore.current;
    final trial = _trial.current;
    if (store.ownership != OwnershipStatus.confirmed || !trial.ready) return;
    final homeCubit = context.read<HomeCubit?>();
    final state = homeCubit?.state;
    if (homeCubit == null || state is! HomeLoaded) return;
    // Never two saves at once: the player's own save is not overwritten.
    if (homeCubit.isSavingAvatar) return;
    final user = state.userInfo;
    final saved = user.avatarId;
    if (saved == null) return;
    final look = context.read<RewardsCubit?>()?.snapshotFor(user.id);
    if (saved == 'a49') {
      if (look == null || look.flameEquipped) return;
    } else if (AvatarCatalog.isSeason(saved)) {
      // Only a loaded answer that lists the avatar as not owned takes it away.
      // Missing, failed, or silent about it: the avatar is never touched.
      final season = context.read<SeasonCubit?>()?.snapshotFor(user.id);
      if (season == null || !season.lacksAvatar(saved)) return;
    } else if (!AvatarCatalog.isValid(saved) ||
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
    if (wasTried) {
      final product = StoreSnapshot.productForAvatar(removed);
      if (product != null) {
        _analytics.track(
          AvatarSheetEvent(step: AvatarSheetStep.trialEnded, product: product),
        );
      }
      _pendingTrialLine = removed;
      if (ShellTab.of(context, HomeTab.play)) _announceTrialOver(removed);
    }
  }

  /// One quiet line, once: the 24 hours of [avatarId] are over.
  void _announceTrialOver(String avatarId) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;
    final l10n = context.l10n;
    _pendingTrialLine = null;
    messenger.removeCurrentSnackBar();
    final line = messenger.showSnackBar(
      SnackBar(
        key: const Key('trial-over-line'),
        content: Text(
          l10n.avatarTrialOver,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        action: SnackBarAction(
          label: l10n.avatarTrialOverAction,
          onPressed: () {
            // Never on top of another screen, least of all a game.
            if (mounted && ShellTab.of(context, HomeTab.play)) {
              _openLockedSheet(avatarId);
            }
          },
        ),
      ),
    );
    // The messenger is shared by the tabs, so close the line when leaving Play.
    var open = true;
    unawaited(line.closed.then((_) => open = false));
    _closeTrialLine = () {
      if (open && messenger.mounted) line.close();
    };
  }

  VoidCallback? _closeTrialLine;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reconcileFailed = false;
      reconcileAvatar();
    }
  }
}
