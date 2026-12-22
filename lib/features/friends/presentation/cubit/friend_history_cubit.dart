import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/repositories/friends_repository.dart';

class FriendHistoryState extends Equatable {
  const FriendHistoryState({
    this.history,
    this.isLoading = false,
    this.loadError,
  });

  /// Last known data; kept on screen while refreshing or after a failed
  /// refresh. Dropped when the friend is no longer a friend.
  final FriendHistory? history;
  final bool isLoading;

  /// Set when the last load failed; cleared by the next load.
  final AppErrorCode? loadError;

  @override
  List<Object?> get props => [history, isLoading, loadError];
}

/// History with one friend. Needs only the friend's id.
class FriendHistoryCubit extends Cubit<FriendHistoryState> {
  FriendHistoryCubit({
    required FriendsRepository repository,
    required String friendId,
    AnalyticsService analytics = const NoopAnalyticsService(),
  }) : _repository = repository,
       _friendId = friendId,
       _analytics = analytics,
       super(const FriendHistoryState());

  final FriendsRepository _repository;
  final String _friendId;
  final AnalyticsService _analytics;

  int _loadVersion = 0;

  /// Once per opened screen, not per reload.
  void trackOpened() => _analytics.track(const FriendHistoryOpenedEvent());

  /// First load, retry and pull to refresh.
  Future<void> load() async {
    if (isClosed) return;
    final version = ++_loadVersion;
    emit(FriendHistoryState(history: state.history, isLoading: true));

    final result = await _repository.getHistory(_friendId);
    if (isClosed || version != _loadVersion) return;
    emit(
      result.fold(
        (failure) => FriendHistoryState(
          // Someone who is not a friend must not stay on screen.
          history: failure.code == AppErrorCode.notFriends
              ? null
              : state.history,
          loadError: failure.code,
        ),
        (history) => FriendHistoryState(history: history),
      ),
    );
  }
}
