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

  // ignore: unused_field
  final FriendsRepository _repository;
  // ignore: unused_field
  final AnalyticsService _analytics;
  final String roomId;

  /// Silent on failure: the buttons simply do not appear.
  Future<void> load() => throw UnimplementedError();

  /// Sends a request, or accepts theirs when the relation is incoming.
  ResultFuture<FriendRequestOutcome> add(String playerId) =>
      throw UnimplementedError();
}
