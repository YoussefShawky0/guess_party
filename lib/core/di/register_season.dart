import 'package:get_it/get_it.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/season/data/repositories/season_repository_impl.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';

void registerSeasonFeature(GetIt sl) {
  sl.registerLazySingleton<SeasonRepository>(
    () => SeasonRepositoryImpl(client: sl()),
  );
  sl.registerLazySingleton(
    () => SeasonCubit(repository: sl(), users: sl<AuthSessionService>()),
    dispose: (cubit) => cubit.close(),
  );
}
