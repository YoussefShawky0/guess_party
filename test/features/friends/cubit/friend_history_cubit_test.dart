import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/friends/data/models/friend_history_model.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';

import '../data/friend_history_test_data.dart';
import 'friends_fakes.dart';

void main() {
  late FakeFriendsRepository repository;
  late RecordingAnalytics analytics;
  late FriendHistoryCubit cubit;
  final first = FriendHistoryModel.fromJson(historyJson());
  final second = FriendHistoryModel.fromJson(
    historyJson(overrides: {'games': 8, 'rounds': 27}),
  );

  setUp(() {
    repository = FakeFriendsRepository();
    analytics = RecordingAnalytics();
    cubit = FriendHistoryCubit(
      repository: repository,
      friendId: 'f1',
      analytics: analytics,
    );
    addTearDown(cubit.close);
  });

  Future<void> loaded(FriendHistory history) async {
    final load = cubit.load();
    repository.histories.last.complete(Right(history));
    await load;
  }

  test('loads the history of the friend it was made for', () async {
    final load = cubit.load();
    expect(cubit.state.isLoading, isTrue);
    expect(cubit.state.history, isNull);
    expect(repository.historyRequests, ['f1']);

    repository.histories.single.complete(Right(first));
    await load;

    expect(cubit.state.history, first);
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.state.loadError, isNull);
  });

  test('a reload keeps the old data until the new one arrives', () async {
    await loaded(first);

    final reload = cubit.load();
    expect(cubit.state.isLoading, isTrue);
    expect(cubit.state.history, first);

    repository.histories.last.complete(Right(second));
    await reload;
    expect(cubit.state.history, second);
    expect(cubit.state.isLoading, isFalse);
  });

  test('a failed first load is an error without data', () async {
    final load = cubit.load();
    repository.histories.single.complete(failed(AppErrorCode.network));
    await load;

    expect(cubit.state.history, isNull);
    expect(cubit.state.loadError, AppErrorCode.network);
    expect(cubit.state.isLoading, isFalse);
  });

  test('a failed reload keeps the data and says why', () async {
    await loaded(first);

    final reload = cubit.load();
    repository.histories.last.complete(failed(AppErrorCode.network));
    await reload;

    expect(cubit.state.history, first);
    expect(cubit.state.loadError, AppErrorCode.network);

    // The next load clears the error.
    final retry = cubit.load();
    expect(cubit.state.loadError, isNull);
    repository.histories.last.complete(Right(second));
    await retry;
    expect(cubit.state.history, second);
    expect(cubit.state.loadError, isNull);
  });

  test('NOT_FRIENDS removes what was on screen', () async {
    await loaded(first);

    final reload = cubit.load();
    repository.histories.last.complete(failed(AppErrorCode.notFriends));
    await reload;

    expect(cubit.state.history, isNull);
    expect(cubit.state.loadError, AppErrorCode.notFriends);
  });

  test('only the latest load can finish', () async {
    final stale = cubit.load();
    final current = cubit.load();

    repository.histories.last.complete(Right(second));
    await current;
    repository.histories.first.complete(Right(first));
    await stale;

    expect(cubit.state.history, second);
    expect(cubit.state.isLoading, isFalse);
  });

  test('a load that ends after close does nothing', () async {
    final load = cubit.load();
    await cubit.close();
    repository.histories.single.complete(Right(first));
    await load;
    expect(cubit.state.history, isNull);
  });

  test('tracks the opening once, without any id or name', () async {
    cubit.trackOpened();
    await loaded(first);
    await loaded(second);
    await Future<void>.delayed(Duration.zero);

    expect(analytics.events.map((e) => e.name), ['friend_history_opened']);
    expect(analytics.events.single.params, isEmpty);
  });
}
