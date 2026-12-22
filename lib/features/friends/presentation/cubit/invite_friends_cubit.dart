import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

class InviteFriendsState extends Equatable {
  const InviteFriendsState({
    this.friends,
    this.isLoading = false,
    this.loadError,
    this.busyUserIds = const {},
    this.invitedUserIds = const {},
  });

  /// Null until loaded; empty when the player has no friends yet.
  final List<FriendPerson>? friends;
  final bool isLoading;
  final AppErrorCode? loadError;
  final Set<String> busyUserIds;

  /// Invited since this cubit was created.
  final Set<String> invitedUserIds;

  @override
  List<Object?> get props => [
    friends,
    isLoading,
    loadError,
    busyUserIds,
    invitedUserIds,
  ];
}

/// Waiting room (Online Mode): invite friends to [roomId].
class InviteFriendsCubit extends Cubit<InviteFriendsState> {
  InviteFriendsCubit({
    required FriendsRepository repository,
    required this.roomId,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const InviteFriendsState());

  final FriendsRepository _repository;
  final AnalyticsService _analytics;
  final String roomId;

  int _loadVersion = 0;

  Future<void> load() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    emit(
      InviteFriendsState(
        friends: state.friends,
        isLoading: true,
        busyUserIds: state.busyUserIds,
        invitedUserIds: state.invitedUserIds,
      ),
    );

    final result = await _repository.getOverview();
    if (isClosed || version != _loadVersion) return;
    emit(
      InviteFriendsState(
        friends: result.fold(
          (_) => state.friends,
          (overview) => List.unmodifiable(overview.friends),
        ),
        loadError: result.fold((failure) => failure.code, (_) => null),
        busyUserIds: state.busyUserIds,
        invitedUserIds: state.invitedUserIds,
      ),
    );
  }

  /// Null on success.
  Future<AppErrorCode?> invite(String userId) async {
    if (isClosed || state.busyUserIds.contains(userId)) {
      return AppErrorCode.duplicateAction;
    }
    if (state.invitedUserIds.contains(userId)) return null;
    emit(
      InviteFriendsState(
        friends: state.friends,
        isLoading: state.isLoading,
        loadError: state.loadError,
        busyUserIds: Set.unmodifiable({...state.busyUserIds, userId}),
        invitedUserIds: state.invitedUserIds,
      ),
    );

    final result = await _repository.inviteToRoom(
      roomId: roomId,
      friendId: userId,
    );
    final error = result.fold((failure) => failure.code, (_) => null);
    if (isClosed) return error;
    if (error == null) _analytics.track(const FriendInviteSentEvent());
    emit(
      InviteFriendsState(
        friends: state.friends,
        isLoading: state.isLoading,
        loadError: state.loadError,
        busyUserIds: Set.unmodifiable({...state.busyUserIds}..remove(userId)),
        invitedUserIds: error == null
            ? Set.unmodifiable({...state.invitedUserIds, userId})
            : state.invitedUserIds,
      ),
    );
    return error;
  }
}
