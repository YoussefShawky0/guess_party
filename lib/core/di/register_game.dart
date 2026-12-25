import 'package:get_it/get_it.dart';
import 'package:guess_party/features/game/data/datasources/game_remote_data_source.dart';
import 'package:guess_party/features/game/data/repositories/game_repository_impl.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';

void registerGameFeature(GetIt sl) {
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
