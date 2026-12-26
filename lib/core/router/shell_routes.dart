import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/arena/presentation/views/arena_view.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';
import 'package:guess_party/features/home/presentation/shell/home_shell.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';

/// The shell fades in where it stands. The platform's slide would move the dark
/// room sideways over the splash, which has the same colour, at every launch.
Page<void> homeShellPage({required LocalKey key, required Widget child}) =>
    CustomTransitionPage<void>(
      key: key,
      transitionDuration: const Duration(milliseconds: 200),
      transitionsBuilder: (_, animation, _, child) =>
          FadeTransition(opacity: animation, child: child),
      child: child,
    );

List<RouteBase> shellRoutes(ShellPageObserver pages) => [
  StatefulShellRoute.indexedStack(
    notifyRootObserver: false,
    pageBuilder: (context, state, navigation) {
      final userId = sl<AuthSessionService>().currentUserId;
      final shell = MultiBlocProvider(
        key: ValueKey(userId),
        providers: [
          BlocProvider(create: (_) => sl<HomeCubit>()),
          BlocProvider(
            create: (_) => sl<BadgeSummaryCubit>(param1: userId ?? ''),
          ),
          BlocProvider(create: (_) => sl<FriendsCubit>()),
          if (userId != null)
            BlocProvider(create: (_) => sl<FriendInvitesCubit>(param1: userId)),
          BlocProvider(create: (_) => sl<ChallengesCubit>()),
          BlocProvider(create: (_) => sl<CupsCubit>()),
        ],
        child: HomeShell(navigation: navigation, pages: pages),
      );
      return homeShellPage(key: state.pageKey, child: shell);
    },
    branches: [
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (context, state) => HomeView(
              config: sl<AppConfig>(),
              storeService: sl<StoreService>(),
            ),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.arena,
            builder: (context, state) => const ArenaView(),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.friends,
            // The tab stays alive, so it must follow the user: a guest may
            // secure the account from another tab.
            builder: (context, state) =>
                BlocSelector<HomeCubit, HomeState, bool>(
                  selector: (state) => state is HomeLoaded
                      ? state.userInfo.isAnonymous
                      : sl<AuthSessionService>().isAnonymous,
                  builder: (context, isGuest) => FriendsView(isGuest: isGuest),
                ),
          ),
        ],
      ),
      StatefulShellBranch(
        routes: [
          GoRoute(
            path: AppRoutes.profile,
            builder: (context, state) =>
                ProfileView(storeService: sl<StoreService>()),
          ),
        ],
      ),
    ],
  ),
];
