import 'package:get_it/get_it.dart';
import 'package:guess_party/features/cups/data/datasources/cups_remote_data_source.dart';
import 'package:guess_party/features/cups/data/repositories/cups_repository_impl.dart';
import 'package:guess_party/features/cups/domain/repositories/cups_repository.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';

void registerCupsFeature(GetIt sl) {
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
}
