import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

class FriendsState extends Equatable {
  const FriendsState({
    this.overview,
    this.isLoading = false,
    this.loadError,
    this.busyUserIds = const {},
    this.isAddingByCode = false,
  });

  /// Last known data; kept on screen while refreshing or after a failure.
  final FriendsOverview? overview;
  final bool isLoading;

  /// Set when the last load failed; cleared by the next load.
  final AppErrorCode? loadError;

  /// People with an action in flight; disable their buttons.
  final Set<String> busyUserIds;
  final bool isAddingByCode;

  /// Requests waiting for my answer (Home badge).
  int get pendingCount => overview?.incoming.length ?? 0;

  @override
  List<Object?> get props => [
    overview,
    isLoading,
    loadError,
    busyUserIds,
    isAddingByCode,
  ];
}

/// Friends screen, and the request count on Home.
///
/// Actions refresh the overview and return their result: null (or Right) on
/// success. They never throw.
class FriendsCubit extends Cubit<FriendsState> {
  FriendsCubit({
    required FriendsRepository repository,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _analytics = analytics,
       super(const FriendsState());

  // ignore: unused_field
  final FriendsRepository _repository;
  // ignore: unused_field
  final AnalyticsService _analytics;

  /// First load, retry and refresh.
  Future<void> load() => throw UnimplementedError();

  ResultFuture<FriendRequestOutcome> addByCode(String code) =>
      throw UnimplementedError();

  Future<AppErrorCode?> respond(String userId, {required bool accept}) =>
      throw UnimplementedError();

  /// Removes a friend or cancels a sent request.
  Future<AppErrorCode?> remove(String userId) => throw UnimplementedError();

  Future<AppErrorCode?> block(String userId) => throw UnimplementedError();

  Future<AppErrorCode?> unblock(String userId) => throw UnimplementedError();
}
