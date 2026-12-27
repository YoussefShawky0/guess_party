import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/rewards/presentation/own_frame_builder.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/reward_celebration_host.dart';
import 'package:guess_party/features/season/presentation/widgets/season_celebration_host.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/crew_scene_lamp.dart';

import '../cubit/home_cubit.dart';
import '../cubit/home_state.dart';
import 'home_tab_bar.dart';
import 'shell_messages.dart';
import 'shell_tab.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.navigation, required this.pages});

  final StatefulNavigationShell navigation;
  final ShellPageObserver pages;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  final _lastRefresh = <HomeTab, Duration>{};
  final _controllers = {
    for (final tab in HomeTab.values) tab: ScrollController(),
  };
  Route<dynamic>? _route;
  HomeTab? _previousTab;
  bool _started = false;
  bool _wasCovered = false;
  bool _resuming = false;
  bool _scheduled = false;
  bool _foreground = true;
  bool _awaitingFirstHome = true;
  late final _tabBarLight = AnimationController(
    vsync: this,
    duration: lampOnLength,
    value: 1,
  );

  HomeTab get _selected => HomeTab.values[widget.navigation.currentIndex];
  bool get _covered => widget.pages.topPage.value != _route;
  HomeTab? get _visible => _foreground && !_covered ? _selected : null;

  @override
  void initState() {
    super.initState();
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    WidgetsBinding.instance.addObserver(this);
    widget.pages.topPage.addListener(_pageChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.pages.topPage.removeListener(_pageChanged);
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _tabBarLight.dispose();
    super.dispose();
  }

  void _pageChanged() {
    if (_covered) _wasCovered = true;
    if (SchedulerBinding.instance.schedulerPhase !=
        SchedulerPhase.persistentCallbacks) {
      setState(() {});
    } else {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    setState(() {
      _foreground = state == AppLifecycleState.resumed;
      if (_foreground) _resuming = true;
    });
  }

  void _scheduleRefresh() {
    if (_scheduled) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (mounted) _refreshVisibleTab();
    });
  }

  void _refreshVisibleTab() {
    final tab = _visible;
    final resumed = _resuming;
    _resuming = false;
    final invites = context.read<FriendInvitesCubit?>();
    if (resumed && _started && invites != null) _quiet(invites.refresh);
    final becameVisible = tab != _previousTab;
    _previousTab = tab;
    if (tab == null) return;
    if ((becameVisible || resumed || _wasCovered) && tab == HomeTab.arena) {
      context.read<ChallengesCubit>().trackViewed();
    }
    final force = _wasCovered;
    _wasCovered = false;
    if (_started && !becameVisible && !resumed && !force) return;

    final now = SchedulerBinding.instance.currentSystemFrameTimeStamp;
    final last = _lastRefresh[tab];
    // Coming back to the app always reloads: anything may have changed.
    if (!force &&
        !resumed &&
        last != null &&
        now - last < const Duration(seconds: 15)) {
      return;
    }
    _lastRefresh[tab] = now;

    if (!_started) {
      _started = true;
      invites?.start();
      _refreshUser();
      _quiet(context.read<BadgeSummaryCubit>().load);
      _quiet(context.read<FriendsCubit>().load);
      _refreshArena();
      return;
    }

    switch (tab) {
      case HomeTab.play:
        _refreshUser();
        _quiet(context.read<FriendsCubit>().load);
        _refreshArena();
      case HomeTab.arena:
        _refreshArena();
      case HomeTab.crew:
        _quiet(context.read<FriendsCubit>().load);
      case HomeTab.me:
        _refreshUser();
        _quiet(context.read<BadgeSummaryCubit>().load);
        _quiet(context.read<FriendsCubit>().load);
    }
  }

  void _refreshUser() {
    final cubit = context.read<HomeCubit>();
    if (cubit.state is HomeLoading || cubit.state is HomeSignedOut) return;
    _quiet(
      cubit.state is HomeLoaded ? cubit.refreshUserInfo : cubit.loadUserInfo,
    );
  }

  void _quiet(Future<void> Function() load) {
    unawaited(Future.sync(load).catchError((Object _) {}));
  }

  void _refreshArena() {
    _quiet(context.read<ChallengesCubit>().load);
    _quiet(context.read<CupsCubit>().load);
  }

  void _select(HomeTab tab) {
    if (tab != _selected) {
      widget.navigation.goBranch(tab.index);
      return;
    }
    final controller = _controllers[tab]!;
    if (controller.hasClients) {
      unawaited(
        controller.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        ),
      );
    }
  }

  void _syncTabBar(Type state, {required bool still}) {
    final play = _selected == HomeTab.play;
    if (_awaitingFirstHome &&
        play &&
        (state == HomeInitial || state == HomeLoading)) {
      if (_tabBarLight.value != 0) _tabBarLight.value = 0;
      return;
    }

    final reveal = _awaitingFirstHome && _tabBarLight.value == 0;
    _awaitingFirstHome = false;
    if (!play || state != HomeLoaded || still || !_foreground || _covered) {
      if (!_tabBarLight.isCompleted) _tabBarLight.value = 1;
    } else if (reveal) {
      _tabBarLight.forward();
    }
  }

  Widget _tabBar() => AnimatedBuilder(
    animation: _tabBarLight,
    child: OwnFrameBuilder(
      builder: (context, frame) =>
          HomeTabBar(selected: _selected, onTap: _select, frameId: frame),
    ),
    builder: (context, bar) {
      final light = _tabBarLight.value;
      return Stack(
        children: [
          if (light < 1)
            const Positioned.fill(
              child: AnnotatedRegion<SystemUiOverlayStyle>(
                value: SystemUiOverlayStyle(
                  systemNavigationBarColor: CrewSceneColors.nightSky,
                  systemNavigationBarIconBrightness: Brightness.light,
                ),
                child: ColoredBox(color: CrewSceneColors.nightSky),
              ),
            ),
          IgnorePointer(
            ignoring: light == 0,
            child: ExcludeFocus(
              excluding: light == 0,
              child: Opacity(opacity: light, child: bar),
            ),
          ),
        ],
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    _scheduleRefresh();
    final state = context.select((HomeCubit cubit) => cubit.state.runtimeType);
    _syncTabBar(state, still: MediaQuery.disableAnimationsOf(context));
    return ShellTab(
      tab: _visible,
      visible: (tab) => _visible == tab,
      controllers: _controllers,
      child: SeasonCelebrationHost(
        active: _visible == HomeTab.play && state == HomeLoaded,
        child: RewardCelebrationHost(
          // Home itself, in front, with the player loaded.
          active: _visible == HomeTab.play && state == HomeLoaded,
          child: PopScope(
            canPop: _selected == HomeTab.play,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && _selected != HomeTab.play && !_covered) {
                _select(HomeTab.play);
              }
            },
            child: ScaffoldMessenger(
              child: ShellMessages(
                child: Scaffold(
                  resizeToAvoidBottomInset: false,
                  body: widget.navigation,
                  bottomNavigationBar:
                      MediaQuery.viewInsetsOf(context).bottom > 0
                      ? null
                      : _tabBar(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
