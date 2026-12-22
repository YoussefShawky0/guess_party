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
