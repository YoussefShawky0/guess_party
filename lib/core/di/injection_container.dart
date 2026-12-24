import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:get_it/get_it.dart';
import 'package:guess_party/core/data/firebase_analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/data/audioplayers_cue_player.dart';
import 'package:guess_party/core/data/device_game_feedback.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:guess_party/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:guess_party/features/auth/data/datasources/auth_api_client.dart';
import 'package:guess_party/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:guess_party/features/auth/domain/repositories/auth_repository.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/challenges/data/datasources/challenges_remote_data_source.dart';
import 'package:guess_party/features/challenges/data/repositories/challenges_repository_impl.dart';
import 'package:guess_party/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/data/datasources/cups_remote_data_source.dart';
import 'package:guess_party/features/cups/data/repositories/cups_repository_impl.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/friends/data/datasources/friends_remote_data_source.dart';
import 'package:guess_party/features/friends/data/repositories/friends_repository_impl.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';
import 'package:guess_party/features/game/data/datasources/game_remote_data_source.dart';
import 'package:guess_party/features/game/data/repositories/game_repository_impl.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/home/data/datasources/home_remote_data_source.dart';
import 'package:guess_party/features/home/data/repositories/home_repository_impl.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/room/data/datasources/room_remote_data_source.dart';
import 'package:guess_party/features/room/data/repositories/room_repository_impl.dart';
import 'package:guess_party/features/room/data/shared_prefs_room_setup_store.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/cubit/rematch_invite_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_invites_cubit.dart';
import 'package:guess_party/features/stats/data/datasources/stats_remote_data_source.dart';
import 'package:guess_party/features/stats/data/repositories/stats_repository_impl.dart';
import 'package:guess_party/features/stats/data/shared_prefs_seen_badges_store.dart';
import 'package:guess_party/features/stats/data/shared_prefs_badge_summary_store.dart';
import 'package:guess_party/features/stats/domain/badge_summary.dart';
import 'package:guess_party/features/stats/domain/repositories/stats_repository.dart';
import 'package:guess_party/features/stats/presentation/cubit/badge_summary_cubit.dart';
import 'package:guess_party/features/stats/domain/seen_badges_store.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/core/data/supabase_server_clock.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/chat/data/repositories/supabase_chat_repository.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/data/google_ad_consent_service.dart';
import 'package:guess_party/core/data/google_avatar_trial_service.dart';
import 'package:guess_party/core/data/google_interstitial_ad_service.dart';
import 'package:guess_party/core/data/google_play_store_service.dart';
import 'package:guess_party/core/data/google_rewarded_ad_gateway.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';
import 'package:guess_party/core/data/shared_prefs_avatar_trial_storage.dart';
import 'package:guess_party/core/data/store_selection.dart';
import 'package:guess_party/core/data/test_store_service.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:flutter/widgets.dart';

final sl = GetIt.instance;

/// Sounds and haptics must never stop the app from starting: any failure
/// falls back to silent feedback.
Future<GameFeedback> _createGameFeedback() async {
  try {
    final feedback = DeviceGameFeedback(
      preferences: await SharedPreferences.getInstance(),
      player: AudioplayersCuePlayer(),
    );
    unawaited(feedback.preload());
    return feedback;
  } catch (error, stackTrace) {
    unawaited(Sentry.captureException(error, stackTrace: stackTrace));
    return SilentGameFeedback();
  }
}

/// Analytics is optional: without Firebase defines, or if initialization
/// fails or hangs, the app runs with a no-op service.
Future<AnalyticsService> _createAnalytics(AppConfig config) async {
  if (!config.hasFirebase) return const NoopAnalyticsService();
  try {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: config.firebaseApiKey!,
        appId: config.firebaseAppId!,
        projectId: config.firebaseProjectId!,
        messagingSenderId: config.firebaseMessagingSenderId!,
      ),
    ).timeout(const Duration(seconds: 5));
    final service = FirebaseAnalyticsService();
    await service.setCollectionEnabled(config.analyticsCollectionEnabled);
    return service;
  } catch (error, stackTrace) {
    unawaited(Sentry.captureException(error, stackTrace: stackTrace));
    return const NoopAnalyticsService();
  }
}

@visibleForTesting
void registerStoreAndAds({
  required AppConfig config,
  required TargetPlatform? platform,
  required String? flavor,
}) {
  // Ads are Android-only for now: iOS has no AdMob app ID configured yet.
  final adUnitId = config.adMobInterstitialUnitId;
  final rewardedUnitId = config.adMobRewardedUnitId;
  final selection = selectStore(
    platform: platform,
    environment: config.environment,
    appFlavor: flavor,
    adsEnabled: adUnitId != null,
  );
  final store = switch (selection.kind) {
    StoreKind.play => GooglePlayStoreService(adsEnabled: selection.adsEnabled),
    StoreKind.test => TestStoreService(adsEnabled: selection.adsEnabled),
    StoreKind.disabled => const DisabledStoreService(),
  };
  sl.registerSingleton<StoreService>(
    store,
    dispose: (service) => service.dispose(),
  );
  final rewardedEnabled =
      selection.kind != StoreKind.disabled && rewardedUnitId != null;
  final AdConsentService consent = selection.adsEnabled || rewardedEnabled
      ? GoogleAdConsentService()
      : const NoAdConsentService();
  sl.registerSingleton<AdConsentService>(consent);
  if (selection.adsEnabled && adUnitId != null) {
    final ads = GoogleInterstitialAdService(
      adUnitId: adUnitId,
      consent: consent,
      store: store,
    );
    sl.registerSingleton<InterstitialAdService>(
      ads,
      dispose: (_) => ads.dispose(),
    );
  } else {
    sl.registerSingleton<InterstitialAdService>(
      const DisabledInterstitialAdService(),
    );
  }
  if (rewardedEnabled) {
    sl.registerLazySingleton<AvatarTrialService>(
      () => GoogleAvatarTrialService(
        adUnitId: rewardedUnitId,
        consent: consent,
        store: store,
        users: sl<AuthSessionService>(),
        serverClock: sl(),
        ads: GoogleRewardedAdGateway(),
        storage: SharedPrefsAvatarTrialStorage(),
        coordinator: MobileAdsCoordinator.shared,
        binding: WidgetsBinding.instance,
      ),
      dispose: (service) => service.dispose(),
    );
  } else {
    sl.registerSingleton<AvatarTrialService>(
      const DisabledAvatarTrialService(),
    );
  }
  sl.registerFactory(
    () => StoreCubit(service: sl(), analytics: sl(), trialService: sl()),
  );
}

Future<void> init({required AppConfig config}) async {
  sl.registerSingleton<AppConfig>(config);
  sl.registerSingleton<AnalyticsService>(await _createAnalytics(config));
  registerStoreAndAds(
    config: config,
    platform: kIsWeb ? null : defaultTargetPlatform,
    flavor: appFlavor,
  );
  sl.registerSingleton<GameFeedback>(await _createGameFeedback());
  // ============= Theme =============
  final themeCubit = ThemeCubit();
  await themeCubit.loadSavedTheme();
  sl.registerSingleton<ThemeCubit>(themeCubit);

  final localeCubit = LocaleCubit();
  await localeCubit.loadSavedLocale();
  sl.registerSingleton<LocaleCubit>(localeCubit);

  // Supabase Client
  final supabase = Supabase.instance.client;
  sl.registerLazySingleton<SupabaseClient>(() => supabase);
  sl.registerLazySingleton<AuthSessionService>(
    () => SupabaseAuthSessionService(sl()),
  );
  sl.registerLazySingleton<RoomQueryService>(
    () => SupabaseRoomQueryService(sl()),
  );
  sl.registerLazySingleton<ServerClock>(() => SupabaseServerClock(sl()));
  sl.registerLazySingleton(() => TimeSyncService(sl()));
  sl.registerLazySingleton<ChatRepository>(() => SupabaseChatRepository(sl()));

  // ============= Auth Feature =============
  //Auth Cubit
  sl.registerFactory(() => AuthCubit(repository: sl()));

  // Repository
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl(), authSessionService: sl()),
  );
  // Data Sources
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(authApi: sl()),
  );
  sl.registerLazySingleton<AuthApiClient>(() => SupabaseAuthApiClient(sl()));

  // ============= Home Feature =============

  sl.registerFactory(() => HomeCubit(repository: sl()));

  sl.registerLazySingleton<HomeRepository>(
    () => HomeRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<HomeRemoteDataSource>(
    () => HomeRemoteDataSourceImpl(
      supabaseClient: sl(),
      authSessionService: sl(),
    ),
  );

  // ============= Room Feature =============

  sl.registerLazySingleton<RoomSetupStore>(SharedPrefsRoomSetupStore.new);

  sl.registerLazySingleton<RoomRemoteDataSource>(
    () => RoomRemoteDataSourceImpl(client: sl()),
  );

  sl.registerLazySingleton<RoomRepository>(
    () => RoomRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerFactory(() => RoomCubit(repository: sl(), analytics: sl()));

  sl.registerFactoryParam<
    RematchInviteCubit,
    ({String previousRoomId, String userId}),
    void
  >(
    (args, _) => RematchInviteCubit(
      repository: sl(),
      previousRoomId: args.previousRoomId,
      userId: args.userId,
      analytics: sl(),
    ),
  );

  sl.registerFactoryParam<RoomInvitesCubit, String, void>(
    (roomId, _) => RoomInvitesCubit(repository: sl(), roomId: roomId),
  );

  // ============= Friends Feature =============

  sl.registerLazySingleton<FriendsRemoteDataSource>(
    () => FriendsRemoteDataSourceImpl(client: sl()),
  );
  sl.registerLazySingleton<FriendsRepository>(
    () => FriendsRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerFactory(() => FriendsCubit(repository: sl(), analytics: sl()));

  sl.registerFactoryParam<FriendHistoryCubit, String, void>(
    (friendId, _) => FriendHistoryCubit(
      repository: sl(),
      friendId: friendId,
      analytics: sl(),
    ),
  );
  sl.registerFactoryParam<RoomFriendsCubit, String, void>(
    (roomId, _) =>
        RoomFriendsCubit(repository: sl(), roomId: roomId, analytics: sl()),
  );

  sl.registerFactoryParam<InviteFriendsCubit, String, void>(
    (roomId, _) =>
        InviteFriendsCubit(repository: sl(), roomId: roomId, analytics: sl()),
  );

  sl.registerFactoryParam<FriendInvitesCubit, String, void>(
    (userId, _) =>
        FriendInvitesCubit(repository: sl(), userId: userId, analytics: sl()),
  );

  // ============= Challenges Feature =============

  sl.registerLazySingleton<ChallengesRemoteDataSource>(
    () => ChallengesRemoteDataSourceImpl(client: sl()),
  );
  sl.registerLazySingleton<ChallengesRepository>(
    () => ChallengesRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerFactory(() => ChallengesCubit(repository: sl(), analytics: sl()));

  // ============= Cups Feature =============

  sl.registerLazySingleton<CupsRemoteDataSource>(
    () => CupsRemoteDataSourceImpl(client: sl()),
  );
  sl.registerLazySingleton<CupsRepository>(
    () => CupsRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerFactory(() => CupsCubit(repository: sl(), analytics: sl()));

  sl.registerFactoryParam<CupCubit, String, void>(
    (cupId, _) => CupCubit(repository: sl(), cupId: cupId, analytics: sl()),
  );
  sl.registerFactoryParam<RoomCupCubit, String, void>(
    (roomId, _) =>
        RoomCupCubit(repository: sl(), roomId: roomId, analytics: sl()),
  );
  sl.registerFactoryParam<GameOverCupCubit, String, void>(
    (roomId, _) => GameOverCupCubit(repository: sl(), roomId: roomId),
  );

  // ============= Stats Feature =============

  sl.registerLazySingleton<StatsRemoteDataSource>(
    () => StatsRemoteDataSourceImpl(client: sl()),
  );

  sl.registerLazySingleton<StatsRepository>(
    () => StatsRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerLazySingleton<SeenBadgesStore>(() => SharedPrefsSeenBadgesStore());

  sl.registerLazySingleton<SharedPrefsBadgeSummaryStore>(
    () => const SharedPrefsBadgeSummaryStore(),
  );
  sl.registerLazySingleton<BadgeSummaryStore>(
    () => sl<SharedPrefsBadgeSummaryStore>(),
  );
  sl.registerLazySingleton<GuestBannerStore>(
    () => sl<SharedPrefsBadgeSummaryStore>(),
  );

  sl.registerFactoryParam<BadgeSummaryCubit, String, void>(
    (userId, _) =>
        BadgeSummaryCubit(repository: sl(), store: sl(), userId: userId),
  );

  sl.registerFactory(
    () => PlayerStatsCubit(
      repository: sl(),
      seenBadgesStore: sl(),
      analytics: sl(),
    ),
  );

  // ============= Game Feature =============

  sl.registerLazySingleton<GameRemoteDataSource>(
    () => GameRemoteDataSourceImpl(client: sl()),
  );

  sl.registerLazySingleton<GameRepository>(
    () =>
        GameRepositoryImpl(remoteDataSource: sl(), roomRemoteDataSource: sl()),
  );

  sl.registerFactory(
    () =>
        GameCubit(gameRepository: sl(), timeSyncService: sl(), analytics: sl()),
  );

  sl.registerFactory(() => LocalRoleRevealCubit(repository: sl()));
}
