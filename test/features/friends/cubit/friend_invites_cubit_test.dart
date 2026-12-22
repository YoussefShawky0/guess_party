import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';

import 'friends_fakes.dart';

void main() {
  late FakeFriendsRepository repository;
  late RecordingAnalytics analytics;
  late FriendInvitesCubit cubit;

  setUp(() {
    repository = FakeFriendsRepository();
    analytics = RecordingAnalytics();
    cubit = FriendInvitesCubit(
      repository: repository,
      userId: 'me',
      analytics: analytics,
    );
  });

  Future<void> show(List<FriendRoomInvite> cards) async {
    final refreshing = cubit.refresh();
    repository.invites.last.complete(Right(cards));
    await refreshing;
  }

  testWidgets(
    'start subscribes once, each signal refetches, and latest read wins',
    (tester) async {
      cubit.start();
      cubit.start();
      expect(repository.watchedUsers, ['me']);
      expect(repository.activeSubscriptions, 1);
      expect(repository.invites, hasLength(1));

      final realtime = repository.signalStreams.single;
      realtime
        ..add(null)
        ..add(null);
      await tester.pump();
      expect(repository.invites, hasLength(3));
      final latest = card('latest');
      repository.invites[2].complete(Right([latest]));
      await tester.pump();
      repository.invites[0].complete(Right([card('old')]));
      repository.invites[1].complete(const Right([]));
      await tester.pump();
      expect(cubit.state.invites, [latest]);

      unawaited(cubit.refresh());
      repository.invites.last.complete(failed(AppErrorCode.network));
      await tester.pump();
      expect(cubit.state.invites, [latest]);
      unawaited(cubit.close());
      await tester.pump();
      expect(repository.activeSubscriptions, 0);
      expect(cubit.isClosed, isTrue);
      unawaited(realtime.close());
    },
  );

  testWidgets(
    'one timer expires cards in order measured from response receipt',
    (tester) async {
      final soon = card('soon', expiresIn: const Duration(seconds: 2));
      final later = card('later', expiresIn: const Duration(seconds: 4));
      unawaited(cubit.refresh());
      await tester.pump(const Duration(seconds: 5));
      repository.invites.single.complete(
        Right([later, soon, card('already expired', expiresIn: Duration.zero)]),
      );
      await tester.pump();
      expect(cubit.state.invites, [later, soon]);

      await tester.pump(const Duration(seconds: 1));
      unawaited(cubit.refresh());
      repository.invites.last.complete(failed(AppErrorCode.network));
      await tester.pump();
      expect(cubit.state.invites, [later, soon]);
      await tester.pump(const Duration(seconds: 1));
      expect(cubit.state.invites, [later]);
      await tester.pump(const Duration(seconds: 2));
      expect(cubit.state.invites, isEmpty);
      unawaited(cubit.close());
      await tester.pump();
    },
  );

  testWidgets(
    'a newer response replaces the prior expiry and close cancels it',
    (tester) async {
      final original = card('same', expiresIn: const Duration(seconds: 3));
      final refreshed = card('same', expiresIn: const Duration(seconds: 10));
      unawaited(cubit.refresh());
      repository.invites.last.complete(Right([original]));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      unawaited(cubit.refresh());
      repository.invites.last.complete(Right([refreshed]));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(cubit.state.invites, [refreshed]);
      unawaited(cubit.close());
      await tester.pump();
      await tester.pump(const Duration(seconds: 10));
      expect(cubit.state.invites, [refreshed]);
    },
  );

  test(
    'decline hides immediately, ignores stale reads, and tracks success only',
    () async {
      addTearDown(cubit.close);
      final declined = card('declined');
      final second = card('second');
      await show([declined, second]);
      final stale = cubit.refresh();
      final answer = Completer<Either<Failure, void>>();
      repository.write = () => answer.future;
      final declining = cubit.decline(declined);
      expect(cubit.state.invites, [second]);
      await cubit.decline(declined);
      repository.invites.last.complete(Right([declined, second]));
      await stale;
      expect(cubit.state.invites, [second]);
      answer.complete(failed(AppErrorCode.network));
      await declining;
      expect(analytics.events, isEmpty);
      await show([declined, second]);
      expect(cubit.state.invites, [second]);

      repository.write = null;
      await cubit.decline(second);
      expect(cubit.state.invites, isEmpty);
      expect(repository.writes, [
        ('decline', 'declined'),
        ('decline', 'second'),
      ]);
      expect(analytics.events.single.name, 'friend_invite_answered');
      expect(analytics.events.single.params, {'accepted': 'false'});
    },
  );

  test(
    'accept is single-flight, returns joined room, and hides it across refetches',
    () async {
      addTearDown(cubit.close);
      final first = card('first');
      final second = card('second');
      await show([first, second]);

      final answer = Completer<Either<Failure, JoinedFriendRoom>>();
      repository.accept = () => answer.future;
      final accepting = cubit.accept(first);
      expect(cubit.state.joiningInviteId, first.id);
      expect((await cubit.accept(first)).isLeft(), isTrue);
      expect((await cubit.accept(second)).isLeft(), isTrue);
      expect(repository.writes, [('accept', 'first')]);
      expect(analytics.events, isEmpty);
      await show([first, second]);
      expect(cubit.state.joiningInviteId, first.id);
      answer.complete(const Right(joined));
      expect((await accepting).fold((_) => null, (result) => result), joined);
      expect(cubit.state.joiningInviteId, isNull);
      expect(cubit.state.invites, [second]);
      await show([first, second]);
      expect(cubit.state.invites, [second]);
      expect(analytics.events.single.name, 'friend_invite_answered');
      expect(analytics.events.single.params, {'accepted': 'true'});
    },
  );

  for (final code in [
    AppErrorCode.network,
    AppErrorCode.unknown,
    AppErrorCode.roomFull,
    AppErrorCode.inviteNotFound,
    AppErrorCode.inviteExpired,
    AppErrorCode.roomAlreadyStarted,
    AppErrorCode.notFriends,
    AppErrorCode.authRequired,
  ]) {
    test(
      'accept failure ${code.name} clears busy and keeps only retryable cards',
      () async {
        addTearDown(cubit.close);
        final invite = card('pending');
        await show([invite]);
        repository.accept = () async => failed(code);
        final result = await cubit.accept(invite);
        final retryable = {
          AppErrorCode.network,
          AppErrorCode.unknown,
          AppErrorCode.roomFull,
        };
        expect(result.fold((failure) => failure.code, (_) => null), code);
        expect(cubit.state.joiningInviteId, isNull);
        expect(
          cubit.state.invites,
          retryable.contains(code) ? [invite] : isEmpty,
        );
        expect(analytics.events, isEmpty);
      },
    );
  }

  testWidgets('stream errors and completion reconnect with capped backoff', (
    tester,
  ) async {
    cubit.start();
    repository.invites.single.complete(const Right([]));
    for (final seconds in [1, 2, 4, 8, 16, 30, 30]) {
      final attempts = repository.signalStreams.length;
      final stream = repository.signalStreams.last;
      if (attempts.isOdd) {
        stream.addError(StateError('disconnected'));
      } else {
        unawaited(stream.close());
      }
      await tester.pump();
      expect(repository.activeSubscriptions, 0);
      await tester.pump(Duration(milliseconds: seconds * 1000 - 1));
      expect(repository.signalStreams, hasLength(attempts));
      await tester.pump(const Duration(milliseconds: 1));
      expect(repository.signalStreams, hasLength(attempts + 1));
      expect(repository.activeSubscriptions, 1);
      unawaited(stream.close());
    }

    repository.signalStreams.last.add(null);
    await tester.pump();
    expect(repository.invites, hasLength(2));
    repository.invites.last.complete(const Right([]));
    final attempts = repository.signalStreams.length;
    unawaited(repository.signalStreams.last.close());
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(repository.signalStreams, hasLength(attempts + 1));
    unawaited(cubit.close());
    await tester.pump();
    expect(repository.activeSubscriptions, 0);
    unawaited(repository.signalStreams.last.close());
  });

  testWidgets(
    'close cancels a pending reconnect and ignores pending requests',
    (tester) async {
      cubit.start();
      final invite = card('active');
      repository.invites.single.complete(Right([invite]));
      await tester.pump();
      final answer = Completer<Either<Failure, JoinedFriendRoom>>();
      repository.accept = () => answer.future;
      unawaited(cubit.accept(invite));
      unawaited(cubit.refresh());

      final stream = repository.signalStreams.single;
      stream.addError(StateError('disconnected'));
      await tester.pump();
      unawaited(cubit.close());
      await tester.pump();
      answer.complete(const Right(joined));
      repository.invites.last.complete(const Right([]));
      await tester.pump();
      await tester.pump(const Duration(minutes: 3));
      expect(repository.signalStreams, hasLength(1));
      expect(repository.activeSubscriptions, 0);
      expect(analytics.events, isEmpty);
      expect(cubit.state.invites, [invite]);
      unawaited(stream.close());
    },
  );
}
