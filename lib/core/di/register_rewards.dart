import 'package:get_it/get_it.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/rewards/data/repositories/rewards_repository_impl.dart';
import 'package:guess_party/features/rewards/domain/repositories/rewards_repository.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void registerRewardsFeature(GetIt sl) {
  sl.registerLazySingleton<RewardsRepository>(
    () => RewardsRepositoryImpl(client: sl()),
  );
  sl.registerLazySingleton(
    () => RewardsCubit(
      repository: sl(),
      users: sl<AuthSessionService>(),
      currentAvatarId: () {
        final id =
            sl<SupabaseClient>().auth.currentUser?.userMetadata?['avatar_id'];
        return id is String ? id : null;
      },
      // A season avatar the player owns is a valid Flame fallback too.
      ownsAvatar: (id) =>
          sl<StoreService>().current.canUseAvatar(id) ||
          sl<SeasonCubit>().ownsAvatar(id),
    ),
    dispose: (cubit) => cubit.close(),
  );
}
