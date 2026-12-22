import 'package:dartz/dartz.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

class RoomFriendsState extends Equatable {
  const RoomFriendsState({
    this.relations = const {},
    this.busyPlayerIds = const {},
  });

  /// Relation by player id. A player who is missing (still loading, load
  /// failed, or me) gets no friend button.
  final Map<String, FriendRelation> relations;
  final Set<String> busyPlayerIds;

  @override
  List<Object?> get props => [relations, busyPlayerIds];
}

/// Game Over (Online Mode): "add friend" next to the people I just played with.
class RoomFriendsCubit extends Cubit<RoomFriendsState> {
  RoomFriendsCubit({
    required FriendsRepository repository,
    required this.roomId,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const RoomFriendsState());

  final FriendsRepository _repository;
  final AnalyticsService _analytics;
  final String roomId;

  int _loadVersion = 0;

  /// Silent on failure: the buttons simply do not appear.
  Future<void> load() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    final result = await _repository.getRoomRelations(roomId);
    if (isClosed || version != _loadVersion) return;
    result.fold(
      (_) {},
      (relations) => emit(
        RoomFriendsState(
          relations: Map.unmodifiable(relations),
          busyPlayerIds: state.busyPlayerIds,
        ),
      ),
    );
  }

  /// Sends a request, or accepts theirs when the relation is incoming.
  ResultFuture<FriendRequestOutcome> add(String playerId) async {
    if (isClosed || state.busyPlayerIds.contains(playerId)) {
      return const Left(
        ServerFailure(
          'Add player unavailable',
          code: AppErrorCode.duplicateAction,
        ),
      );
    }
    emit(
      RoomFriendsState(
        relations: state.relations,
        busyPlayerIds: Set.unmodifiable({...state.busyPlayerIds, playerId}),
      ),
    );

    final result = await _repository.sendRequestToPlayer(playerId);
    if (isClosed) return result;
    final relations = result.fold((_) => state.relations, (outcome) {
      // A load started before this mutation may have read the old relation.
      ++_loadVersion;
      _analytics.track(
        const FriendRequestSentEvent(source: FriendRequestSource.gameOver),
      );
      return Map<String, FriendRelation>.unmodifiable({
        ...state.relations,
        playerId: switch (outcome) {
          FriendRequestOutcome.sent => FriendRelation.outgoing,
          FriendRequestOutcome.accepted => FriendRelation.friends,
        },
      });
    });
    emit(
      RoomFriendsState(
        relations: relations,
        busyPlayerIds: Set.unmodifiable(
          {...state.busyPlayerIds}..remove(playerId),
        ),
      ),
    );
    return result;
  }
}
