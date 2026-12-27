import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/router/route_message_page.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/game/presentation/views/local_role_reveal_view.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/features/report/presentation/player_reporting.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/cubit/countdown_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_invites_cubit.dart';
import 'package:guess_party/features/room/presentation/views/countdown_view.dart';
import 'package:guess_party/features/room/presentation/views/create_room_view.dart';
import 'package:guess_party/features/room/presentation/views/join_room_view.dart';
import 'package:guess_party/features/room/presentation/views/waiting_room_view.dart';
import 'package:guess_party/l10n/l10n.dart';

List<RouteBase> roomRoutes() => [
  //room flow
  GoRoute(
    path: AppRoutes.createRoom,
    builder: (context, state) {
      final session = sl<AuthSessionService>();
      if (session.currentUserId == null) {
        return RouteMessagePage(title: context.l10n.userNotAuthenticated);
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
    builder: (context, state) {
      final session = sl<AuthSessionService>();
      final userId = session.currentUserId;
      return MultiBlocProvider(
        providers: [
          BlocProvider(create: (_) => sl<RoomCubit>()),
          // Loaded once: the tab shell below keeps the live subscription.
          if (userId != null)
            BlocProvider(
              create: (_) => sl<FriendInvitesCubit>(param1: userId)..refresh(),
            ),
        ],
        child: JoinRoomView(session: session),
      );
    },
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
          currentUserIdResolver: () => sl<AuthSessionService>().currentUserId,
          // The view only uses it for Online rooms.
          createInviteFriendsCubit: () =>
              sl<InviteFriendsCubit>(param1: roomId),
          // Also only for Online rooms; "Play again" sends its cup along.
          createRoomCupCubit: () => sl<RoomCupCubit>(param1: roomId),
          initialCupId: state.extra is String ? state.extra as String : null,
          reporting: PlayerReporting(
            reports: sl<ReportRepository>(),
            chat: sl<ChatRepository>(),
          ),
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
];
