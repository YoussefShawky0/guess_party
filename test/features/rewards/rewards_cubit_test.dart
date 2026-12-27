import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/domain/repositories/rewards_repository.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Users implements CurrentUserSource {
  @override
  String? currentUserId = 'first';

  final _changes = StreamController<String?>.broadcast(sync: true);

  @override
  Stream<String?> get userIdChanges => _changes.stream;

  void change(String? userId) {
    currentUserId = userId;
    _changes.add(userId);
  }
}

class _Repository implements RewardsRepository {
  _Repository(this.read);

  ResultFuture<RewardsSnapshot> Function() read;
  int reads = 0;
  String? fallback;

  @override
  ResultFuture<RewardsSnapshot> getMyRewards() {
    reads++;
    return read();
  }

  @override
  ResultFuture<RewardsSnapshot> setMyFrame(FrameId frameId) => read();

  @override
  ResultFuture<RewardsSnapshot> setMyFlame(
    bool enabled, {
    String? fallbackAvatarId,
  }) {
    fallback = fallbackAvatarId;
    return read();
  }
}

RewardsSnapshot _snapshot({
  FrameId frame = FrameId.plain,
  DateTime? flameExpires,
  bool moon = false,
}) {
  final now = DateTime.utc(2027, 1, 8, 12);
  return RewardsSnapshot(
    serverNow: now,
    frameId: frame,
    avatarId: 'a07',
    fallbackAvatarId: null,
    flameEquipped: false,
    items: [
      const RewardItem(id: RewardId.plain, owned: true, progress: 0, target: 0),
      RewardItem(
        id: RewardId.moon,
        owned: moon,
        progress: 4,
        target: 4,
        earnedAt: now,
      ),
      if (flameExpires != null)
        RewardItem(
          id: RewardId.a49,
          owned: flameExpires.isAfter(now),
          progress: 2,
          target: 2,
          earnedAt: now,
          expiresAt: flameExpires,
        ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Users users;
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    users = _Users();
    addTearDown(users._changes.close);
  });

  test(
    'retains the last good snapshot on failures and suppresses missing RPCs',
    () async {
      final snapshot = _snapshot();
      final repo = _Repository(() async => Right(snapshot));
      final cubit = RewardsCubit(repository: repo, users: users);
      addTearDown(cubit.close);
      await cubit.refresh();
      repo.read = () async => const Left(RewardsFailure('FRAME_LOCKED'));
      await cubit.selectFrame(FrameId.moon);
      expect(cubit.state.errorCode, 'FRAME_LOCKED');
      expect(cubit.state.snapshot, snapshot);
      expect(cubit.state.isSaving, isFalse);
      repo.read = () async => const Left(RewardsFailure(null));
      await cubit.refresh();
      expect(cubit.state.errorCode, isNull);
      expect(cubit.state.snapshot, snapshot);
      users.change(null);
      expect(cubit.state, const RewardsState());
    },
  );

  test('overlapping refresh and selection finish in request order', () async {
    final initial = Completer<RewardsSnapshot>();
    final repo = _Repository(() async => Right(await initial.future));
    final cubit = RewardsCubit(repository: repo, users: users);
    addTearDown(cubit.close);
    final selected = _snapshot(frame: FrameId.laurel);
    await Future<void>.delayed(Duration.zero);
    final selecting = cubit.selectFrame(FrameId.laurel);
    final refreshing = cubit.refresh();
    expect(repo.reads, 1);
    expect(cubit.state.isLoading, isTrue);
    repo.read = () async => Right(selected);
    initial.complete(_snapshot());
    await Future.wait([selecting, refreshing]);
    expect(repo.reads, 2);
    expect(cubit.state.snapshot, selected);
  });

  test('ignores an in-flight previous account response', () async {
    final old = Completer<RewardsSnapshot>();
    final repo = _Repository(() async => Right(await old.future));
    final cubit = RewardsCubit(repository: repo, users: users);
    addTearDown(cubit.close);
    await Future<void>.delayed(Duration.zero);
    expect(repo.reads, 1);
    final newSnapshot = _snapshot(frame: FrameId.laurel);
    repo.read = () async => Right(newSnapshot);
    users.change('next');
    await cubit.refresh();
    old.complete(_snapshot(frame: FrameId.moon, moon: true));
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.snapshot, newSnapshot);
    expect(cubit.state.celebrations, isEmpty);
  });

  test(
    'celebrates only usable awards once per account across Cubits',
    () async {
      final snapshot = _snapshot(
        moon: true,
        flameExpires: DateTime.utc(2027, 1, 7),
      );
      final repo = _Repository(() async => Right(snapshot));
      final first = RewardsCubit(repository: repo, users: users);
      await first.refresh();
      expect(first.state.celebrations.map((i) => i.id), [RewardId.moon]);
      first.acknowledgeCelebration();
      await first.refresh();
      expect(first.state.celebrations, isEmpty);
      await first.close();
      final second = RewardsCubit(repository: repo, users: users);
      addTearDown(second.close);
      await second.refresh();
      expect(second.state.celebrations, isEmpty);
      users.change('next');
      await second.refresh();
      expect(second.state.celebrations.map((i) => i.id), [RewardId.moon]);
    },
  );

  test('a reward that was never shown is shown the next time', () async {
    final snapshot = _snapshot(moon: true);
    final repo = _Repository(() async => Right(snapshot));
    final first = RewardsCubit(repository: repo, users: users);
    await first.refresh();
    expect(first.state.celebrations.map((i) => i.id), [RewardId.moon]);
    // The app is closed on the game-over screen: nothing was acknowledged.
    await first.close();

    final second = RewardsCubit(repository: repo, users: users);
    addTearDown(second.close);
    await second.refresh();
    expect(second.state.celebrations.map((i) => i.id), [RewardId.moon]);
    second.acknowledgeCelebration();
    await Future<void>.delayed(Duration.zero);

    final third = RewardsCubit(repository: repo, users: users);
    addTearDown(third.close);
    await third.refresh();
    expect(third.state.celebrations, isEmpty);
  });

  test('several awards queue and are acknowledged one at a time', () async {
    final snapshot = _snapshot(
      moon: true,
      flameExpires: DateTime.utc(2027, 1, 20),
    );
    final repo = _Repository(() async => Right(snapshot));
    final cubit = RewardsCubit(repository: repo, users: users);
    addTearDown(cubit.close);
    await cubit.refresh();
    expect(cubit.state.celebrations.map((i) => i.id), [
      RewardId.moon,
      RewardId.a49,
    ]);

    cubit.acknowledgeCelebration();
    expect(cubit.state.celebrations.map((i) => i.id), [RewardId.a49]);
    expect(cubit.state.snapshot, snapshot);

    // A refresh neither brings the shown one back nor loses the waiting one.
    await cubit.refresh();
    expect(cubit.state.celebrations.map((i) => i.id), [RewardId.a49]);

    cubit.acknowledgeCelebration();
    expect(cubit.state.celebrations, isEmpty);
    await cubit.refresh();
    expect(cubit.state.celebrations, isEmpty);
    cubit.acknowledgeCelebration();
    expect(cubit.state.celebrations, isEmpty);
  });

  test('acknowledging keeps the saving flag and the error code', () async {
    final gate = Completer<RewardsSnapshot>();
    // The Cubit reads once when it is created; the explicit refresh is the
    // second read. Only the save waits for the gate.
    var reads = 0;
    final repo = _Repository(() async {
      if (++reads <= 2) return Right(_snapshot(moon: true));
      return Right(await gate.future);
    });
    final cubit = RewardsCubit(repository: repo, users: users);
    addTearDown(cubit.close);
    await cubit.refresh();
    final saving = cubit.selectFrame(FrameId.moon);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state.isSaving, isTrue);
    cubit.acknowledgeCelebration();
    expect(cubit.state.isSaving, isTrue);
    expect(cubit.state.celebrations, isEmpty);
    gate.complete(_snapshot(frame: FrameId.moon, moon: true));
    await saving;
  });

  test('fallback uses a permanent selection and excludes a trial', () async {
    final repo = _Repository(() async => Right(_snapshot()));
    final cubit = RewardsCubit(
      repository: repo,
      users: users,
      currentAvatarId: () => 'a25',
      ownsAvatar: (id) => id == 'a37',
    );
    addTearDown(cubit.close);
    await cubit.selectFlame(true, fallbackAvatarId: 'a25');
    expect(repo.fallback, AvatarCatalog.defaultFor('first'));
    await cubit.rememberPermanentAvatar('first', 'a37');
    await cubit.selectFlame(true, fallbackAvatarId: 'a25');
    expect(repo.fallback, 'a37');
  });

  test(
    'an owned season avatar is a valid fallback, an unowned one not',
    () async {
      final repo = _Repository(() async => Right(_snapshot()));
      var owned = <String>{};
      final cubit = RewardsCubit(
        repository: repo,
        users: users,
        currentAvatarId: () => 'a50',
        ownsAvatar: owned.contains,
      );
      addTearDown(cubit.close);

      await cubit.selectFlame(true, fallbackAvatarId: 'a50');
      expect(repo.fallback, AvatarCatalog.defaultFor('first'));

      owned = {'a50'};
      final owning = RewardsCubit(
        repository: repo,
        users: users,
        currentAvatarId: () => 'a50',
        ownsAvatar: owned.contains,
      );
      addTearDown(owning.close);
      await owning.selectFlame(true, fallbackAvatarId: 'a50');
      expect(repo.fallback, 'a50');
    },
  );

  test('refreshes at the expiry relative to server time', () async {
    final expiry = DateTime.utc(2027, 1, 8, 12, 0, 0, 20);
    var next = _snapshot(flameExpires: expiry);
    final repo = _Repository(() async {
      final response = next;
      next = _snapshot(flameExpires: DateTime.utc(2027, 1, 7));
      return Right(response);
    });
    final cubit = RewardsCubit(repository: repo, users: users);
    addTearDown(cubit.close);
    await cubit.stream
        .firstWhere(
          (state) => state.snapshot?.item(RewardId.a49)?.owned == false,
        )
        .timeout(const Duration(seconds: 3));
    expect(repo.reads, 2);
  });
}
