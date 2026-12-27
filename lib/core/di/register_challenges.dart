import 'package:get_it/get_it.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/features/challenges/data/datasources/challenges_remote_data_source.dart';
import 'package:guess_party/features/challenges/data/repositories/challenges_repository_impl.dart';
import 'package:guess_party/features/challenges/domain/repositories/challenges_repository.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';

void registerChallengesFeature(GetIt sl) {
  sl.registerLazySingleton<ChallengesRemoteDataSource>(
    () => ChallengesRemoteDataSourceImpl(client: sl()),
  );
  sl.registerLazySingleton<ChallengesRepository>(
    () => ChallengesRepositoryImpl(remoteDataSource: sl()),
  );

  sl.registerFactory(
    () => ChallengesCubit(
      repository: sl(),
      analytics: sl(),
      refreshRewards: () => sl<RewardsCubit>().refresh(),
    ),
  );
}
