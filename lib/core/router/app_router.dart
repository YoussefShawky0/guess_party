import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/resettable_store.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/arena/presentation/views/arena_view.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/views/auth_view.dart';
import 'package:guess_party/features/auth/presentation/views/login_view.dart';
import 'package:guess_party/features/auth/presentation/views/reset_password_view.dart';
import 'package:guess_party/features/auth/presentation/views/account_upgrade_view.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/cup_view.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friend_history_view.dart';
import 'package:guess_party/features/friends/presentation/views/friends_view.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/game_view.dart';
import 'package:guess_party/features/game/presentation/views/local_mode_game_screen.dart';
import 'package:guess_party/features/game/presentation/views/local_role_reveal_view.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/views/home_view.dart';
import 'package:guess_party/features/home/presentation/views/profile_view.dart';
import 'package:guess_party/features/home/presentation/shell/home_shell.dart';
import 'package:guess_party/features/home/presentation/shell/shell_tab.dart';
import 'package:guess_party/features/home/presentation/views/settings_view.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/countdown_cubit.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/cubit/rematch_invite_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_invites_cubit.dart';
import 'package:guess_party/features/room/presentation/views/countdown_view.dart';
import 'package:guess_party/features/room/presentation/views/create_room_view.dart';
import 'package:guess_party/features/room/presentation/views/join_room_view.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/features/stats/presentation/views/stats_view.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/store_view.dart';
import 'package:guess_party/shared/presentation/views/splash_screen.dart';
import 'package:guess_party/l10n/l10n.dart';

class AppRouter {
  static final GoRouter router = create();

  static GoRouter create({String? initialLocation}) =>
      _buildRouter(ShellPageObserver(), initialLocation);

  static GoRouter _buildRouter(
    ShellPageObserver pages,
    String? initialLocation,
  ) => GoRouter(
    initialLocation: initialLocation,
    observers: [pages],
    debugLogDiagnostics: kDebugMode,
    errorBuilder: (context, state) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                context.l10n.pageNotFound,
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              Text(
                context.l10n.routeLabel(state.uri.toString()),
                style: const TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () => context.go(AppRoutes.home),
                child: Text(context.l10n.goHome),
              ),
            ],
          ),
        ),
      );
    },
    routes: [
      //splash screen
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) =>
            SplashScreen(session: sl<AuthSessionService>()),
      ),
      //auth flow
      GoRoute(
        path: AppRoutes.auth,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: AuthView(
            sessionEnded:
                state.uri.queryParameters['reason'] == 'session-ended',
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: const LoginView(),
        ),
      ),
      GoRoute(
        path: AppRoutes.resetPassword,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: ResetPasswordView(session: sl<AuthSessionService>()),
        ),
      ),
      GoRoute(
        path: AppRoutes.accountUpgrade,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<AuthCubit>(),
          child: AccountUpgradeView(
            session: sl<AuthSessionService>(),
            // Only for the hero avatar: a failure keeps the default one.
            loadAvatarId: () async {
              final result = await sl<HomeRepository>().getCurrentUser();
              return result.fold((_) => null, (user) => user.avatarId);
            },
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        notifyRootObserver: false,
        builder: (context, state, navigation) {
          final userId = sl<AuthSessionService>().currentUserId;
          return MultiBlocProvider(
            key: ValueKey(userId),
            providers: [
              BlocProvider(create: (_) => sl<HomeCubit>()),
              BlocProvider(
                create: (_) => sl<BadgeSummaryCubit>(param1: userId ?? ''),
              ),
              BlocProvider(create: (_) => sl<FriendsCubit>()),
              if (userId != null)
                BlocProvider(
                  create: (_) => sl<FriendInvitesCubit>(param1: userId),
                ),
              BlocProvider(create: (_) => sl<ChallengesCubit>()),
              BlocProvider(create: (_) => sl<CupsCubit>()),
            ],
            child: HomeShell(navigation: navigation, pages: pages),
          );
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
                builder: (context, state) =>
                    FriendsView(isGuest: sl<AuthSessionService>().isAnonymous),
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
      GoRoute(
        path: AppRoutes.store,
        builder: (context, state) => BlocProvider(
          create: (_) {
            final cubit = sl<StoreCubit>();
            if (state.extra case final StoreSource source) {
              cubit.trackOpened(source);
            }
            return cubit;
          },
          child: StoreView(
            // Only a test store can forget its purchases.
            onReset: switch (sl<StoreService>()) {
              final ResettableStore store => store.reset,
              _ => null,
            },
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.cupTemplate,
        builder: (context, state) {
          final cupId = state.pathParameters['cupId']!;
          return BlocProvider(
            create: (_) => sl<CupCubit>(param1: cupId)
              ..trackViewed()
              ..load(),
            child: const CupView(),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.friendHistoryTemplate,
        builder: (context, state) {
          final friendId = state.pathParameters['userId']!;
          final myAvatar =
              sl<SupabaseClient>().auth.currentUser?.userMetadata?['avatar_id'];
          return BlocProvider(
            create: (_) => sl<FriendHistoryCubit>(param1: friendId)
              ..trackOpened()
              ..load(),
            child: FriendHistoryView(
              myUserId: sl<AuthSessionService>().currentUserId ?? '',
              myAvatarId: myAvatar is String && AvatarCatalog.isValid(myAvatar)
                  ? myAvatar
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => SettingsView(
          themeCubit: sl<ThemeCubit>(),
          localeCubit: sl<LocaleCubit>(),
          config: sl<AppConfig>(),
          homeRepository: sl<HomeRepository>(),
          storeService: sl<StoreService>(),
          adConsent: sl<AdConsentService>(),
          avatarId: _savedAvatarId(),
        ),
      ),
      GoRoute(
        path: AppRoutes.stats,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<PlayerStatsCubit>()
            ..trackViewed()
            ..load(),
          child: StatsView(
            isGuest: sl<AuthSessionService>().isAnonymous,
            player: _statsPlayer(),
            startAtBadges: state.uri.queryParameters['show'] == 'badges',
          ),
        ),
      ),
      //room flow
      GoRoute(
        path: AppRoutes.createRoom,
        builder: (context, state) {
          final session = sl<AuthSessionService>();
          if (session.currentUserId == null) {
            return Scaffold(
              appBar: AppBar(title: Text(context.l10n.createRoom)),
              body: Center(child: Text(context.l10n.userNotAuthenticated)),
            );
          }
          final extra = state.extra;
          return BlocProvider(
            create: (_) => sl<RoomCubit>(),
            child: CreateRoomView(
              username: session.currentUsername,
              roomQueryService: sl<RoomQueryService>(),
              rematch: extra is RematchSeed ? extra : null,
              storeService: sl<StoreService>(),
              userId: session.currentUserId,
              setupStore: sl<RoomSetupStore>(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.joinRoom,
        builder: (context, state) => BlocProvider(
          create: (_) => sl<RoomCubit>(),
          child: JoinRoomView(session: sl<AuthSessionService>()),
        ),
      ),
      GoRoute(
        path: AppRoutes.roomWaitingTemplate,
        builder: (context, state) {
          final roomId = state.pathParameters['roomId']!;
          return MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => sl<RoomCubit>()
                  ..loadRoomDetails(roomId: roomId)
                  ..watchRoomStatus(roomId: roomId),
              ),
              BlocProvider(
                create: (_) => sl<RoomInvitesCubit>(param1: roomId)..start(),
              ),
            ],
            child: WaitingRoomView(
              roomId: roomId,
              currentUserIdResolver: () =>
                  sl<AuthSessionService>().currentUserId,
              // The view only uses it for Online rooms.
              createInviteFriendsCubit: () =>
                  sl<InviteFriendsCubit>(param1: roomId),
              // Also only for Online rooms; "Play again" sends its cup along.
              createRoomCupCubit: () => sl<RoomCupCubit>(param1: roomId),
              initialCupId: state.extra is String
                  ? state.extra as String
                  : null,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomCountdownTemplate,
        builder: (context, state) {
          final roomId = state.pathParameters['roomId']!;
          return BlocProvider(
            create: (_) => CountdownCubit(
              gameRepository: sl<GameRepository>(),
              roomRepository: sl<RoomRepository>(),
              roomId: roomId,
            ),
            child: CountdownScreen(roomId: roomId),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomRoleRevealTemplate,
        builder: (context, state) {
          final roomId = state.pathParameters['roomId']!;
          final extra = state.extra as Map<String, dynamic>?;
          final preservedScores = extra?['playerScores'] as Map<String, int>?;
          return BlocProvider(
            create: (_) => sl<LocalRoleRevealCubit>()..load(roomId),
            child: LocalRoleRevealScreen(
              roomId: roomId,
              preservedScores: preservedScores,
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomGameTemplate,
        redirect: (context, state) async {
          final roomId = state.pathParameters['roomId']!;
          try {
            final status = await sl<RoomQueryService>().getRoomStatus(roomId);
            if (status == null || status == 'finished') {
              return AppRoutes.home;
            }
          } catch (_) {
            // If we can't check, let the game screen handle it
          }
          return null; // No redirect — proceed to game
        },
        builder: (context, state) {
          final roomId = state.pathParameters['roomId']!;
          final extra = state.extra as Map<String, dynamic>?;
          final preservedScores = extra?['playerScores'] as Map<String, int>?;
          return RepositoryProvider<ChatRepository>.value(
            value: sl<ChatRepository>(),
            child: GameView(
              roomId: roomId,
              preservedScores: preservedScores,
              session: sl<AuthSessionService>(),
              roomRepository: sl<RoomRepository>(),
              createGameCubit: () => sl<GameCubit>(),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomLocalGameTemplate,
        redirect: (context, state) async {
          final roomId = state.pathParameters['roomId']!;
          try {
            final status = await sl<RoomQueryService>().getRoomStatus(roomId);
            if (status == null || status == 'finished') {
              return AppRoutes.home;
            }
          } catch (_) {
            // If we can't check, let the game screen handle it
          }
          return null;
        },
        builder: (context, state) {
          final roomId = state.pathParameters['roomId']!;
          final extra = state.extra as Map<String, dynamic>?;
          final preservedScores = extra?['playerScores'] as Map<String, int>?;
          final session = sl<AuthSessionService>();
          return BlocProvider(
            create: (_) => sl<GameCubit>()
              ..loadGameState(
                roomId: roomId,
                currentPlayerId: session.currentUserId ?? '',
                preservedScores: preservedScores,
              ),
            child: LocalModeGameScreen(roomId: roomId, session: session),
          );
        },
      ),
      GoRoute(
        path: AppRoutes.roomGameOverTemplate,
        builder: (context, state) {
          final extra = state.extra as Map<String, dynamic>?;
          final players = extra?['players'];
          final playerScores = extra?['playerScores'];
          if (extra == null ||
              players is! List<Player> ||
              playerScores is! Map<String, int>) {
            return Scaffold(
              backgroundColor: AppColors.background,
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      context.l10n.gameDataUnavailable,
                      style: TextStyle(fontSize: 18),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () => context.go(AppRoutes.home),
                      child: Text(context.l10n.goHome),
                    ),
                  ],
                ),
              ),
            );
          }
          final roomId = state.pathParameters['roomId']!;
          final gameMode = extra['gameMode'];
          final currentUserId = sl<AuthSessionService>().currentUserId;
          return GameOverView(
            players: players,
            playerScores: playerScores,
            adService: sl<InterstitialAdService>(),
            storeService: sl<StoreService>(),
            roomId: roomId,
            gameMode: gameMode is String
                ? gameMode
                : GameConstants.gameModeOnline,
            currentUserId: currentUserId,
            roomRepository: sl<RoomRepository>(),
            createPlayerStatsCubit: () => sl<PlayerStatsCubit>(),
            createRematchInviteCubit: currentUserId == null
                ? null
                : () => sl<RematchInviteCubit>(
                    param1: (previousRoomId: roomId, userId: currentUserId),
                  ),
            // Online Mode only: Shared-Device players have no account.
            createRoomFriendsCubit:
                gameMode is! String || gameMode == GameConstants.gameModeOnline
                ? () => sl<RoomFriendsCubit>(param1: roomId)
                : null,
            createChallengesCubit:
                gameMode is! String || gameMode == GameConstants.gameModeOnline
                ? () => sl<ChallengesCubit>()
                : null,
            createGameOverCupCubit:
                gameMode is! String || gameMode == GameConstants.gameModeOnline
                ? () => sl<GameOverCupCubit>(param1: roomId)
                : null,
          );
        },
      ),
    ],
  );
}

/// The avatar saved on the account, or null when missing or unknown.
String? _savedAvatarId() {
  final id = sl<SupabaseClient>().auth.currentUser?.userMetadata?['avatar_id'];
  return id is String && AvatarCatalog.isValid(id) ? id : null;
}

StatsPlayer _statsPlayer() {
  final session = sl<AuthSessionService>();
  return StatsPlayer(
    name: session.currentUsername,
    id: session.currentUserId,
    avatarId: _savedAvatarId(),
  );
}
