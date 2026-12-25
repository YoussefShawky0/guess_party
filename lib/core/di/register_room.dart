import 'package:get_it/get_it.dart';
import 'package:guess_party/features/room/data/datasources/room_remote_data_source.dart';
import 'package:guess_party/features/room/data/repositories/room_repository_impl.dart';
import 'package:guess_party/features/room/data/shared_prefs_room_setup_store.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/cubit/rematch_invite_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/cubit/room_invites_cubit.dart';

void registerRoomFeature(GetIt sl) {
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
}
