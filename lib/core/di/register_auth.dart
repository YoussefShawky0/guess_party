import 'package:get_it/get_it.dart';
import 'package:guess_party/features/auth/data/datasources/auth_api_client.dart';
import 'package:guess_party/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:guess_party/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:guess_party/features/auth/domain/repositories/auth_repository.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';

void registerAuthFeature(GetIt sl) {
  sl.registerFactory(() => AuthCubit(repository: sl()));

  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(remoteDataSource: sl(), authSessionService: sl()),
  );
  sl.registerLazySingleton<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(authApi: sl()),
  );
  sl.registerLazySingleton<AuthApiClient>(() => SupabaseAuthApiClient(sl()));
}
