import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:guess_party/core/services/analytics_service.dart'
    show StoreSource;
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/resettable_store.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/cup_view.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/friend_history_view.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/views/app_icon_view.dart';
import 'package:guess_party/features/home/presentation/views/settings_view.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/rewards/presentation/views/frames_view.dart';
import 'package:guess_party/features/season/presentation/season_wear.dart';
import 'package:guess_party/features/season/presentation/views/album_view.dart';
import 'package:guess_party/features/season/presentation/views/road_view.dart';
import 'package:guess_party/features/season/presentation/views/season_view.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/features/stats/presentation/views/stats_view.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/store_view.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;

List<RouteBase> socialRoutes() => [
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
      return BlocProvider(
        create: (_) => sl<FriendHistoryCubit>(param1: friendId)
          ..trackOpened()
          ..load(),
        child: FriendHistoryView(
          myUserId: sl<AuthSessionService>().currentUserId ?? '',
          myAvatarId: _savedAvatarId(),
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
      usageConsent: sl<UsageConsentService>(),
      avatarId: _savedAvatarId(),
    ),
  ),
  GoRoute(
    path: AppRoutes.frames,
    builder: (context, state) {
      final session = sl<AuthSessionService>();
      return FramesView(
        userId: session.currentUserId ?? '',
        name: session.currentUsername,
        avatarId: _savedAvatarId(),
      );
    },
  ),
  GoRoute(
    path: AppRoutes.appIcon,
    builder: (context, state) => AppIconView(service: sl<AppIconService>()),
  ),
  GoRoute(
    path: AppRoutes.road,
    builder: (context, state) {
      final session = sl<AuthSessionService>();
      final router = GoRouter.of(context);
      return RoadView(
        userId: session.currentUserId ?? '',
        name: session.currentUsername,
        avatarId: _savedAvatarId(),
        onOpenSeason: () => router.push<void>(AppRoutes.season),
      );
    },
  ),
  GoRoute(
    path: AppRoutes.season,
    builder: (context, state) {
      final session = sl<AuthSessionService>();
      final userId = session.currentUserId ?? '';
      return SeasonView(
        userId: userId,
        name: session.currentUsername,
        avatarId: _savedAvatarId(),
        // The shell's Home cubit is not reachable from here: the account is
        // saved directly, and Home re-reads it when it is in front again.
        onWear: (avatarId) => wearOwnedAvatar(
          avatarId,
          userId: userId,
          save: (id) async =>
              (await sl<HomeRepository>().updateAvatar(id)).isRight(),
          rewards: sl<RewardsCubit>(),
        ),
      );
    },
  ),
  GoRoute(
    path: AppRoutes.album,
    builder: (context, state) {
      final session = sl<AuthSessionService>();
      return AlbumView(
        userId: session.currentUserId ?? '',
        name: session.currentUsername,
        avatarId: _savedAvatarId(),
      );
    },
  ),
  GoRoute(
    path: AppRoutes.friendAlbumTemplate,
    builder: (context, state) {
      final friendId = state.pathParameters['userId']!;
      final friend = state.extra is FriendPerson
          ? state.extra! as FriendPerson
          : null;
      return AlbumView(
        userId: friendId,
        friendId: friendId,
        name: friend?.displayName ?? '',
        avatarId: friend?.avatarId,
        frame: friend?.frameId ?? FrameId.plain,
      );
    },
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
];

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
