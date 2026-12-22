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

  // ignore: unused_field
  final FriendsRepository _repository;
  // ignore: unused_field
  final AnalyticsService _analytics;
  final String roomId;

  Future<void> load() => throw UnimplementedError();

  /// Null on success.
  Future<AppErrorCode?> invite(String userId) => throw UnimplementedError();
}
