import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/cubit/home_cubit.dart';
import 'package:guess_party/features/home/presentation/cubit/home_state.dart';

void main() {
  test('emits signed out when the cubit remains active', () async {
    final repository = _ControlledHomeRepository();
    final cubit = _buildCubit(repository);
    addTearDown(cubit.close);
    final stateExpectation = expectLater(
      cubit.stream,
      emits(isA<HomeSignedOut>()),
    );

    final signOutFuture = cubit.signOutUser();
    repository.completeSignOut();

    await signOutFuture;
    await stateExpectation;
  });

  group('changeAvatar', () {
    test('shows the new avatar and saves it', () async {
      final repository = _AvatarRepository();
      final cubit = _buildCubit(repository);
      addTearDown(cubit.close);
      await cubit.loadUserInfo();

      await cubit.changeAvatar('a07');

      expect(repository.saved, ['a07']);
      final state = cubit.state as HomeLoaded;
      expect(state.userInfo.avatarId, 'a07');
      expect(state.avatarSaveFailed, isFalse);
      expect(state.userInfo.username, 'Sam');
    });

    test('rolls back and flags the failure when saving fails', () async {
      final repository = _AvatarRepository(failUpdate: true);
      final cubit = _buildCubit(repository);
      addTearDown(cubit.close);
      await cubit.loadUserInfo();
      final states = <HomeState>[];
      final sub = cubit.stream.listen(states.add);

      await cubit.changeAvatar('a07');
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect((states.first as HomeLoaded).userInfo.avatarId, 'a07');
      final last = cubit.state as HomeLoaded;
      expect(last.userInfo.avatarId, 'a01');
      expect(last.avatarSaveFailed, isTrue);
    });

    test('picking the current avatar does not call the server', () async {
      final repository = _AvatarRepository();
      final cubit = _buildCubit(repository);
      addTearDown(cubit.close);
      await cubit.loadUserInfo();

      await cubit.changeAvatar('a01');

      expect(repository.saved, isEmpty);
    });

    test('says whether the avatar was saved', () async {
      final ok = _AvatarRepository();
      final okCubit = _buildCubit(ok);
      addTearDown(okCubit.close);
      await okCubit.loadUserInfo();
      expect(await okCubit.changeAvatar('a07'), isTrue);
      expect(await okCubit.changeAvatar('a07'), isTrue, reason: 'already');

      final bad = _AvatarRepository(failUpdate: true);
      final badCubit = _buildCubit(bad);
      addTearDown(badCubit.close);
      await badCubit.loadUserInfo();
      expect(await badCubit.changeAvatar('a07'), isFalse);
    });

    test('a quiet failure raises no flag', () async {
      final cubit = _buildCubit(_AvatarRepository(failUpdate: true));
      addTearDown(cubit.close);
      await cubit.loadUserInfo();
      await cubit.changeAvatar('a07', quiet: true);
      final state = cubit.state as HomeLoaded;
      expect(state.userInfo.avatarId, 'a01');
      expect(state.avatarSaveFailed, isFalse);
    });

    group('with saves that finish later', () {
      late _GateRepository repository;
      late HomeCubit cubit;

      setUp(() async {
        repository = _GateRepository();
        cubit = _buildCubit(repository);
        addTearDown(cubit.close);
        await cubit.loadUserInfo();
      });

      String? shown() => (cubit.state as HomeLoaded).userInfo.avatarId;

      test('a failed quiet reset never overwrites a newer pick', () async {
        final reset = cubit.changeAvatar('a02', quiet: true);
        final pick = cubit.changeAvatar('a07');
        expect(shown(), 'a07');

        await repository.waitForCall(0);

        repository.finish(0, ok: false);
        expect(await reset, isFalse);
        await Future<void>.delayed(Duration.zero);
        expect(shown(), 'a07', reason: 'the pick stays on screen');
        expect((cubit.state as HomeLoaded).avatarSaveFailed, isFalse);

        await repository.waitForCall(1);
        repository.finish(1, ok: true);
        expect(await pick, isTrue);
        expect(shown(), 'a07');
        expect(repository.saved, ['a02', 'a07']);
      });

      test(
        'a newer pick of the same avatar still wins over a failure',
        () async {
          final first = cubit.changeAvatar('a02');
          final second = cubit.changeAvatar('a03');
          final third = cubit.changeAvatar('a02');
          expect(shown(), 'a02');

          await repository.waitForCall(0);
          repository.finish(0, ok: false);
          await first;
          expect(shown(), 'a02', reason: 'the third pick is on screen');

          await repository.waitForCall(1);
          repository.finish(1, ok: true);
          await second;
          await repository.waitForCall(2);
          repository.finish(2, ok: true);
          expect(await third, isTrue);
          expect(shown(), 'a02');
          expect(repository.saved, ['a02', 'a03', 'a02']);
        },
      );

      test('saves leave one at a time, in the order asked', () async {
        final first = cubit.changeAvatar('a02');
        final second = cubit.changeAvatar('a03');
        await Future<void>.delayed(Duration.zero);
        expect(repository.saved, ['a02'], reason: 'the second waits');
        expect(cubit.isSavingAvatar, isTrue);

        await repository.waitForCall(0);

        repository.finish(0, ok: true);
        await first;
        await repository.waitForCall(1);
        expect(repository.saved, ['a02', 'a03']);
        repository.finish(1, ok: true);
        await second;
        expect(cubit.isSavingAvatar, isFalse);
        expect(shown(), 'a03');
      });

      test(
        'a failure puts back what the server has, not an older guess',
        () async {
          final first = cubit.changeAvatar('a02');
          final second = cubit.changeAvatar('a03');

          await repository.waitForCall(0);

          repository.finish(0, ok: false);
          await first;
          await repository.waitForCall(1);
          repository.finish(1, ok: false);
          await second;

          expect(shown(), 'a01');
          expect((cubit.state as HomeLoaded).avatarSaveFailed, isTrue);
        },
      );

      test('never saves for an account that is no longer on screen', () async {
        final first = cubit.changeAvatar('a02');
        final second = cubit.changeAvatar('a03');
        await repository.waitForCall(0);
        repository.next = const UserInfo(
          id: 'other',
          username: 'Kim',
          isAnonymous: false,
          email: 'k@example.com',
          isLegacyAccount: false,
          avatarId: 'a09',
        );
        await cubit.loadUserInfo();

        await repository.waitForCall(0);

        repository.finish(0, ok: true);
        await first;
        expect(await second, isFalse);

        expect(repository.saved, ['a02']);
        expect(shown(), 'a09');
        expect((cubit.state as HomeLoaded).userInfo.id, 'other');
      });
    });
  });

  group('refreshUserInfo', () {
    late _RefreshRepository repository;
    late HomeCubit cubit;

    setUp(() {
      repository = _RefreshRepository();
      cubit = _buildCubit(repository);
      addTearDown(cubit.close);
    });

    UserInfo server({String? avatarId = 'a01', String id = 'u1'}) => UserInfo(
      id: id,
      username: 'Sam',
      isAnonymous: false,
      email: 's@example.com',
      isLegacyAccount: false,
      needsPassword: true,
      avatarId: avatarId,
    );

    String? shown() => (cubit.state as HomeLoaded).userInfo.avatarId;

    test('applies the fresh account without a loading state', () async {
      await cubit.loadUserInfo();
      final states = <HomeState>[];
      final sub = cubit.stream.listen(states.add);
      repository.next = server();

      await cubit.refreshUserInfo();
      await Future<void>.delayed(Duration.zero);
      await sub.cancel();

      expect(states, hasLength(1));
      expect(states.single, isA<HomeLoaded>());
      expect((cubit.state as HomeLoaded).userInfo.needsPassword, isTrue);
    });

    test('does not repeat an old avatar-save failure', () async {
      await cubit.loadUserInfo();
      final save = cubit.changeAvatar('a07');
      await repository.waitForCall(0);
      repository.finish(0, ok: false);
      await save;
      expect((cubit.state as HomeLoaded).avatarSaveFailed, isTrue);
      repository.next = server();

      await cubit.refreshUserInfo();

      final state = cubit.state as HomeLoaded;
      expect(state.avatarSaveFailed, isFalse);
      expect(state.userInfo.needsPassword, isTrue);
    });

    test('does nothing unless Home is loaded', () async {
      await cubit.refreshUserInfo();

      expect(cubit.state, isA<HomeInitial>());
      expect(repository.loads, 0);
    });

    test('ignores a failure and keeps what is shown', () async {
      await cubit.loadUserInfo();
      final before = cubit.state;
      repository.fail = true;

      await cubit.refreshUserInfo();

      expect(cubit.state, before);
    });

    test('ignores an answer for another account', () async {
      await cubit.loadUserInfo();
      final before = cubit.state;
      repository.next = server(id: 'other');

      await cubit.refreshUserInfo();

      expect(cubit.state, before);
    });

    test('keeps the picked avatar while its save runs', () async {
      await cubit.loadUserInfo();
      final save = cubit.changeAvatar('a07');
      await repository.waitForCall(0);
      repository.next = server();

      await cubit.refreshUserInfo();

      expect(shown(), 'a07');
      expect((cubit.state as HomeLoaded).userInfo.needsPassword, isTrue);

      repository.finish(0, ok: false);
      await save;
      // The failed save falls back to what the server had before it.
      expect(shown(), 'a01');
    });

    test('keeps the avatar of a save started during the fetch', () async {
      await cubit.loadUserInfo();
      repository.fetchGate = Completer<void>();
      repository.next = server();
      final refresh = cubit.refreshUserInfo();

      final save = cubit.changeAvatar('a07');
      await repository.waitForCall(0);
      repository.fetchGate!.complete();
      await refresh;

      expect(shown(), 'a07');
      expect((cubit.state as HomeLoaded).userInfo.needsPassword, isTrue);
      repository.finish(0, ok: true);
      await save;
    });

    test('does not emit after the cubit closes', () async {
      await cubit.loadUserInfo();
      repository.fetchGate = Completer<void>();
      repository.next = server();
      final refresh = cubit.refreshUserInfo();
      await cubit.close();
      repository.fetchGate!.complete();

      await expectLater(refresh, completes);
    });
  });

  test('does not emit when sign out finishes after the cubit closes', () async {
    final repository = _ControlledHomeRepository();
    final cubit = _buildCubit(repository);

    final signOutFuture = cubit.signOutUser();
    await cubit.close();
    repository.completeSignOut();

    await expectLater(signOutFuture, completes);
    expect(cubit.isClosed, isTrue);
  });
}

class _AvatarRepository implements HomeRepository {
  _AvatarRepository({this.failUpdate = false});

  final bool failUpdate;
  final saved = <String>[];

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() async => const Right(
    UserInfo(
      id: 'u1',
      username: 'Sam',
      isAnonymous: false,
      email: 's@example.com',
      isLegacyAccount: false,
      avatarId: 'a01',
    ),
  );

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) async {
    saved.add(avatarId);
    return failUpdate
        ? const Left<Failure, void>(ServerFailure('boom'))
        : const Right<Failure, void>(null);
  }

  @override
  Future<Either<Failure, void>> signOut() async =>
      const Right<Failure, void>(null);

  @override
  Future<Either<Failure, void>> deleteAccount() async =>
      const Right<Failure, void>(null);
}

/// Saves wait until the test finishes them, one by one.
class _GateRepository extends _AvatarRepository {
  final _gates = <Completer<bool>>[];
  UserInfo? next;

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() async {
    final other = next;
    return other != null ? Right(other) : super.getCurrentUser();
  }

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) async {
    saved.add(avatarId);
    final gate = Completer<bool>();
    _gates.add(gate);
    return await gate.future
        ? const Right<Failure, void>(null)
        : const Left<Failure, void>(ServerFailure('boom'));
  }

  /// Completes the [index]th save that started.
  void finish(int index, {required bool ok}) => _gates[index].complete(ok);

  Future<void> waitForCall(int index) async {
    while (_gates.length <= index) {
      await Future<void>.delayed(Duration.zero);
    }
  }
}

/// Reads can fail or wait; saves wait like [_GateRepository].
class _RefreshRepository extends _GateRepository {
  bool fail = false;
  int loads = 0;
  Completer<void>? fetchGate;

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() async {
    loads++;
    await fetchGate?.future;
    if (fail) return const Left<Failure, UserInfo>(ServerFailure('boom'));
    return super.getCurrentUser();
  }
}

HomeCubit _buildCubit(HomeRepository repository) {
  return HomeCubit(repository: repository);
}

class _ControlledHomeRepository implements HomeRepository {
  final _signOutCompleter = Completer<Either<Failure, void>>();

  void completeSignOut() {
    _signOutCompleter.complete(const Right<Failure, void>(null));
  }

  @override
  Future<Either<Failure, UserInfo>> getCurrentUser() async {
    return const Right(
      UserInfo(
        id: 'user-id',
        username: 'Tester',
        isAnonymous: false,
        email: 'tester@example.com',
        isLegacyAccount: false,
      ),
    );
  }

  @override
  Future<Either<Failure, void>> updateAvatar(String avatarId) async =>
      const Right<Failure, void>(null);

  @override
  Future<Either<Failure, void>> signOut() => _signOutCompleter.future;

  @override
  Future<Either<Failure, void>> deleteAccount() async {
    return const Right<Failure, void>(null);
  }
}
