import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/domain/entities/friends_overview.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';

import 'friends_fakes.dart';

const _original = FriendsOverview(myFriendCode: 'ABCDEFGH', incoming: [person]);
const _latest = FriendsOverview(myFriendCode: 'ABCDEFGH', friends: [person]);

AppErrorCode? _error<T>(Either<Failure, T> result) =>
    result.fold((failure) => failure.code, (_) => null);

void main() {
  late FakeFriendsRepository repository;
  late RecordingAnalytics analytics;

  setUp(() {
    repository = FakeFriendsRepository();
    analytics = RecordingAnalytics();
  });

  test(
    'Friends preserves its overview and only the latest load can finish',
    () async {
      final cubit = FriendsCubit(repository: repository);
      addTearDown(cubit.close);

      final initial = cubit.load();
      repository.overviews.last.complete(const Right(_original));
      await initial;
      expect(cubit.state.pendingCount, 1);

      final stale = cubit.load();
      final current = cubit.load();
      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.overview, _original);
      repository.overviews.last.complete(failed(AppErrorCode.network));
      await current;
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.loadError, AppErrorCode.network);
      expect(cubit.state.overview, _original);
      repository.overviews[1].complete(const Right(_latest));
      await stale;
      expect(cubit.state.overview, _original);
      expect(cubit.state.loadError, AppErrorCode.network);

      final retry = cubit.load();
      expect(cubit.state.loadError, isNull);
      repository.overviews.last.complete(const Right(_latest));
      await retry;
      expect(cubit.state.overview, _latest);
      expect(cubit.state.pendingCount, 0);
    },
  );

  test(
    'Friends add by code guards double taps, refreshes, and tracks success only',
    () async {
      final cubit = FriendsCubit(repository: repository, analytics: analytics);
      addTearDown(cubit.close);

      repository.request = () async => failed(AppErrorCode.friendCodeNotFound);
      expect(
        _error(await cubit.addByCode('invalid')),
        AppErrorCode.friendCodeNotFound,
      );
      expect(cubit.state.isAddingByCode, isFalse);
      expect(repository.overviews, isEmpty);
      expect(analytics.events, isEmpty);

      repository.request = null;
      final adding = cubit.addByCode('ab-cd 2345');
      expect(cubit.state.isAddingByCode, isTrue);
      expect(
        _error(await cubit.addByCode('again')),
        AppErrorCode.duplicateAction,
      );
      expect(repository.writes, [('code', 'invalid'), ('code', 'ab-cd 2345')]);
      repository.overviews.single.complete(failed(AppErrorCode.network));
      expect(
        await adding,
        const Right<Failure, FriendRequestOutcome>(FriendRequestOutcome.sent),
      );
      expect(cubit.state.isAddingByCode, isFalse);
      expect(cubit.state.loadError, AppErrorCode.network);
      expect(analytics.events.single.name, 'friend_request_sent');
      expect(analytics.events.single.params, {'source': 'code'});
    },
  );

  test(
    'Friends guards by person, clears busy flags and refreshes every successful write',
    () async {
      final cubit = FriendsCubit(repository: repository);
      addTearDown(cubit.close);
      final answer = Completer<Either<Failure, void>>();
      repository.write = () => answer.future;
      final responding = cubit.respond('first', accept: true);
      expect(await cubit.block('first'), AppErrorCode.duplicateAction);

      repository.write = null;
      final removing = cubit.remove('second');
      expect(cubit.state.busyUserIds, {'first', 'second'});
      await Future<void>.delayed(Duration.zero);
      repository.overviews.single.complete(const Right(_latest));
      expect(await removing, isNull);
      expect(cubit.state.busyUserIds, {'first'});

      answer.complete(failed(AppErrorCode.friendRequestNotFound));
      expect(await responding, AppErrorCode.friendRequestNotFound);
      expect(cubit.state.busyUserIds, isEmpty);
      expect(repository.overviews, hasLength(1));

      for (final action in [cubit.block, cubit.unblock]) {
        final pending = action('first');
        await Future<void>.delayed(Duration.zero);
        repository.overviews.last.complete(failed(AppErrorCode.network));
        expect(await pending, isNull);
        expect(cubit.state.busyUserIds, isEmpty);
        expect(cubit.state.overview, _latest);
      }
      expect(repository.overviews, hasLength(3));
      expect(repository.writes, [
        ('respond', 'first', true),
        ('remove', 'second'),
        ('block', 'first'),
        ('unblock', 'first'),
      ]);
    },
  );

  test('Friends can close during an action or load', () async {
    final cubit = FriendsCubit(repository: repository, analytics: analytics);
    final load = cubit.load();
    final adding = cubit.addByCode('code');
    await cubit.close();
    repository.overviews.single.complete(const Right(_latest));
    await load;
    expect((await adding).isRight(), isTrue);
    expect(repository.overviews, hasLength(1));
    expect(analytics.events, isEmpty);
  });

  test(
    'Room Friends fails silently and updates relations from both outcomes',
    () async {
      final cubit = RoomFriendsCubit(
        repository: repository,
        roomId: 'room',
        analytics: analytics,
      );
      addTearDown(cubit.close);
      final load = cubit.load();
      repository.roomRelations.single.complete(failed(AppErrorCode.network));
      await load;
      expect(cubit.state, const RoomFriendsState());

      final sent = cubit.add('first');
      expect(cubit.state.busyPlayerIds, {'first'});
      expect(_error(await cubit.add('first')), AppErrorCode.duplicateAction);
      expect((await sent).isRight(), isTrue);
      expect(cubit.state.relations['first'], FriendRelation.outgoing);

      final stale = cubit.load();
      repository.request = () async =>
          const Right(FriendRequestOutcome.accepted);
      expect((await cubit.add('second')).isRight(), isTrue);
      repository.roomRelations.last.complete(
        const Right({'second': FriendRelation.incoming}),
      );
      await stale;
      expect(cubit.state.relations, {
        'first': FriendRelation.outgoing,
        'second': FriendRelation.friends,
      });

      repository.request = () async => failed(AppErrorCode.network);
      expect(_error(await cubit.add('third')), AppErrorCode.network);
      expect(cubit.state.relations.containsKey('third'), isFalse);
      expect(cubit.state.busyPlayerIds, isEmpty);
      expect(repository.writes, [
        ('player', 'first'),
        ('player', 'second'),
        ('player', 'third'),
      ]);
      expect(analytics.events.map((event) => event.name), [
        'friend_request_sent',
        'friend_request_sent',
      ]);
      expect(analytics.events.map((event) => event.params), [
        {'source': 'game_over'},
        {'source': 'game_over'},
      ]);
    },
  );

  test('Room Friends can close with a request and load pending', () async {
    final cubit = RoomFriendsCubit(
      repository: repository,
      roomId: 'room',
      analytics: analytics,
    );
    final load = cubit.load();
    final request = cubit.add('player');
    await cubit.close();
    repository.roomRelations.single.complete(
      const Right({'player': FriendRelation.none}),
    );
    await load;
    expect((await request).isRight(), isTrue);
    expect(analytics.events, isEmpty);
  });

  test(
    'Invite Friends marks only successes and preserves flags through loads',
    () async {
      final cubit = InviteFriendsCubit(
        repository: repository,
        roomId: 'room',
        analytics: analytics,
      );
      addTearDown(cubit.close);
      final load = cubit.load();
      final answer = Completer<Either<Failure, void>>();
      repository.write = () => answer.future;
      final inviting = cubit.invite('friend');
      expect(cubit.state.busyUserIds, {'friend'});
      expect(await cubit.invite('friend'), AppErrorCode.duplicateAction);
      repository.overviews.single.complete(const Right(_latest));
      await load;
      expect(cubit.state.friends, [person]);
      expect(cubit.state.busyUserIds, {'friend'});

      answer.complete(failed(AppErrorCode.notFriends));
      expect(await inviting, AppErrorCode.notFriends);
      expect(cubit.state.busyUserIds, isEmpty);
      expect(cubit.state.invitedUserIds, isEmpty);
      expect(analytics.events, isEmpty);

      repository.write = null;
      expect(await cubit.invite('friend'), isNull);
      expect(cubit.state.invitedUserIds, {'friend'});
      expect(cubit.state.busyUserIds, isEmpty);
      expect(await cubit.invite('friend'), isNull);
      expect(repository.writes, [
        ('invite', 'room', 'friend'),
        ('invite', 'room', 'friend'),
      ]);
      expect(analytics.events.single.name, 'friend_invite_sent');
      expect(analytics.events.single.params, isEmpty);

      final failingLoad = cubit.load();
      repository.overviews.last.complete(failed(AppErrorCode.network));
      await failingLoad;
      expect(cubit.state.loadError, AppErrorCode.network);
      expect(cubit.state.friends, [person]);
      expect(cubit.state.invitedUserIds, {'friend'});
    },
  );

  test('Invite Friends can close with a request and load pending', () async {
    final cubit = InviteFriendsCubit(
      repository: repository,
      roomId: 'room',
      analytics: analytics,
    );
    final load = cubit.load();
    final invite = cubit.invite('friend');
    await cubit.close();
    repository.overviews.single.complete(const Right(_latest));
    await load;
    expect(await invite, isNull);
    expect(analytics.events, isEmpty);
  });
}
