import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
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

  final FriendsRepository _repository;
  final AnalyticsService _analytics;

  int _loadVersion = 0;

  /// First load, retry and refresh.
  Future<void> load() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    emit(
      FriendsState(
        overview: state.overview,
        isLoading: true,
        busyUserIds: state.busyUserIds,
        isAddingByCode: state.isAddingByCode,
      ),
    );

    final result = await _repository.getOverview();
    if (isClosed || version != _loadVersion) return;
    emit(
      FriendsState(
        overview: result.fold((_) => state.overview, (overview) => overview),
        loadError: result.fold((failure) => failure.code, (_) => null),
        busyUserIds: state.busyUserIds,
        isAddingByCode: state.isAddingByCode,
      ),
    );
  }

  ResultFuture<FriendRequestOutcome> addByCode(String code) async {
    if (isClosed || state.isAddingByCode) {
      return const Left(
        ServerFailure(
          'Add by code unavailable',
          code: AppErrorCode.duplicateAction,
        ),
      );
    }
    _emitBusy(isAddingByCode: true);
    try {
      final result = await _repository.sendRequestByCode(code);
      if (isClosed) return result;
      if (result.isRight()) {
        _analytics.track(
          const FriendRequestSentEvent(source: FriendRequestSource.code),
        );
        await load();
      }
      return result;
    } finally {
      if (!isClosed) _emitBusy(isAddingByCode: false);
    }
  }

  Future<AppErrorCode?> respond(String userId, {required bool accept}) =>
      _actOnUser(
        userId,
        () => _repository.respondToRequest(userId: userId, accept: accept),
      );

  /// Removes a friend or cancels a sent request.
  Future<AppErrorCode?> remove(String userId) =>
      _actOnUser(userId, () => _repository.removeFriend(userId));

  Future<AppErrorCode?> block(String userId) =>
      _actOnUser(userId, () => _repository.blockUser(userId));

  Future<AppErrorCode?> unblock(String userId) =>
      _actOnUser(userId, () => _repository.unblockUser(userId));

  Future<AppErrorCode?> _actOnUser(
    String userId,
    ResultVoid Function() action,
  ) async {
    if (isClosed || state.busyUserIds.contains(userId)) {
      return AppErrorCode.duplicateAction;
    }
    _emitBusy(userIds: {...state.busyUserIds, userId});
    try {
      final result = await action();
      if (!isClosed && result.isRight()) await load();
      return result.fold((failure) => failure.code, (_) => null);
    } finally {
      if (!isClosed) {
        _emitBusy(userIds: {...state.busyUserIds}..remove(userId));
      }
    }
  }

  void _emitBusy({Set<String>? userIds, bool? isAddingByCode}) {
    emit(
      FriendsState(
        overview: state.overview,
        isLoading: state.isLoading,
        loadError: state.loadError,
        busyUserIds: userIds == null
            ? state.busyUserIds
            : Set.unmodifiable(userIds),
        isAddingByCode: isAddingByCode ?? state.isAddingByCode,
      ),
    );
  }
}
