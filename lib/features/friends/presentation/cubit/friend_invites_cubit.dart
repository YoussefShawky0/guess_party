import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

class FriendInvitesState extends Equatable {
  const FriendInvitesState({this.invites = const [], this.joiningInviteId});

  /// Usable invites, newest first.
  final List<FriendRoomInvite> invites;

  /// The invite being accepted; disable every invite button while set.
  final String? joiningInviteId;

  @override
  List<Object?> get props => [invites, joiningInviteId];
}

/// Home: live invites from friends. Provide it once, on Home only.
class FriendInvitesCubit extends Cubit<FriendInvitesState> {
  FriendInvitesCubit({
    required FriendsRepository repository,
    required this.userId,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const FriendInvitesState());

  // ignore: unused_field
  final FriendsRepository _repository;
  // ignore: unused_field
  final AnalyticsService _analytics;
  final String userId;

  /// Subscribes and loads. Safe to call twice. Failures stay silent.
  void start() => throw UnimplementedError();

  /// Refetches (app resumed).
  Future<void> refresh() => throw UnimplementedError();

  /// On failure the invite disappears if it can no longer be used, and stays
  /// when a retry makes sense (for example no connection).
  ResultFuture<JoinedFriendRoom> accept(FriendRoomInvite invite) =>
      throw UnimplementedError();

  /// Hides the card at once; telling the server is best effort.
  Future<void> decline(FriendRoomInvite invite) => throw UnimplementedError();
}
