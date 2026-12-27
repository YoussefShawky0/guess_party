import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/room_redirect.dart';
import 'package:guess_party/core/router/route_message_page.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/game_view.dart';
import 'package:guess_party/features/game/presentation/views/local_mode_game_screen.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/features/report/presentation/player_reporting.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/rematch_invite_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';

List<RouteBase> gameRoutes() => [
  GoRoute(
    path: AppRoutes.roomGameTemplate,
    redirect: redirectFinishedRoomHome,
    builder: (context, state) {
      final roomId = state.pathParameters['roomId']!;
      final extra = state.extra as Map<String, dynamic>?;
      final preservedScores = extra?['playerScores'] as Map<String, int>?;
      return MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ChatRepository>.value(value: sl<ChatRepository>()),
          RepositoryProvider<ReportRepository>.value(
            value: sl<ReportRepository>(),
          ),
        ],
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
    redirect: redirectFinishedRoomHome,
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
        return RouteMessagePage(title: context.l10n.gameDataUnavailable);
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
        gameMode: gameMode is String ? gameMode : GameConstants.gameModeOnline,
        currentUserId: currentUserId,
        roomRepository: sl<RoomRepository>(),
        reporting: PlayerReporting(
          reports: sl<ReportRepository>(),
          chat: sl<ChatRepository>(),
        ),
        createPlayerStatsCubit: () {
          // The room is finished: the server has written its receipts.
          unawaited(sl<SeasonCubit>().sync());
          // Online results refresh rewards after the weekly challenge sync.
          if (gameMode == GameConstants.gameModeLocal) {
            unawaited(sl<RewardsCubit>().refresh());
          }
          return sl<PlayerStatsCubit>();
        },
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
];
