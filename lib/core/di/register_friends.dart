import 'package:get_it/get_it.dart';
import 'package:guess_party/features/friends/data/datasources/friends_remote_data_source.dart';
import 'package:guess_party/features/friends/data/repositories/friends_repository_impl.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';

void registerFriendsFeature(GetIt sl) {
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
}
