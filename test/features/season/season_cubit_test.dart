import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/season_fakes.dart';

/// A server that reports the delta once: a repeat earns nothing.
FakeSeasonRepository _earningOnce(SeasonDelta delta) {
  var told = false;
  return FakeSeasonRepository(() async {
    final snapshot = seasonSnapshot(delta: told ? const SeasonDelta() : delta);
    told = true;
    return Right(snapshot);
  });
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'setExtras sends the intent and keeps the answer of the server',
    () async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot());
      final cubit = await loadedSeason(repository);
      addTearDown(cubit.close);
      repository.save = () async =>
          Right(seasonSnapshot(extras: const ['gold'], nameColor: 'gold'));
      expect(await cubit.setExtras(nameColor: 'gold'), isNull);
      expect(repository.extras, [(nameColor: 'gold', victoryId: null)]);
      expect(cubit.state.snapshot?.nameColor, 'gold');
      expect(cubit.state.isSaving, isFalse);

      repository.save = () =>
          FakeSeasonRepository.refusing(SeasonRefusal.itemLocked);
      expect(
        await cubit.setExtras(victoryId: 'pyramid'),
        SeasonRefusal.itemLocked,
      );
      // A refusal changes nothing the player sees.
      expect(cubit.state.snapshot?.nameColor, 'gold');
    },
  );

  test('loads when the account is known and is then available', () async {
    final repository = FakeSeasonRepository.answering(seasonSnapshot());
    final cubit = SeasonCubit(repository: repository, users: SwitchableUser());
    expect(cubit.state.isLoading, isTrue);
    expect(cubit.state.isAvailable, isFalse);

    await cubit.sync();

    expect(cubit.state.isAvailable, isTrue);
    expect(cubit.state.snapshot!.coins, 166);
    expect(cubit.ownsAvatar('a50'), isTrue);
    expect(cubit.ownsAvatar('a51'), isFalse);
    await cubit.close();
  });

  test('a server without the functions leaves everything hidden', () async {
    final repository = FakeSeasonRepository(
      () => FakeSeasonRepository.refusing(SeasonRefusal.missing),
    );
    final cubit = await loadedSeason(repository);

    expect(cubit.state.isAvailable, isFalse);
    expect(cubit.state.isLoading, isFalse);
    expect(cubit.ownsAvatar('a50'), isFalse);

    // Coming back does not ask a server that has no such function.
    final asked = repository.syncs;
    cubit.onResume();
    await Future<void>.delayed(Duration.zero);
    expect(repository.syncs, asked);
    await cubit.close();
  });

  test(
    'nothing loaded because of the network is asked again on resume',
    () async {
      var up = false;
      final repository = FakeSeasonRepository(
        () async => up
            ? Right(seasonSnapshot())
            : const Left(SeasonFailure(SeasonRefusal.unavailable)),
      );
      final cubit = await loadedSeason(repository);
      expect(cubit.state.isAvailable, isFalse);

      up = true;
      cubit.onResume();
      await cubit.sync();

      expect(cubit.state.isAvailable, isTrue);
      await cubit.close();
    },
  );

  test('a failed read keeps what was loaded', () async {
    var up = true;
    final repository = FakeSeasonRepository(
      () async => up
          ? Right(seasonSnapshot())
          : const Left(SeasonFailure(SeasonRefusal.unavailable)),
    );
    final cubit = await loadedSeason(repository);

    up = false;
    final refusal = await cubit.sync();

    expect(refusal, SeasonRefusal.unavailable);
    expect(cubit.state.isAvailable, isTrue);
    expect(cubit.state.isLoading, isFalse);
    await cubit.close();
  });

  test('requests run one after the other', () async {
    final first = Completer<Either<SeasonFailure, SeasonSnapshot>>();
    var calls = 0;
    final repository = FakeSeasonRepository(() {
      calls++;
      return calls == 1
          ? first.future
          : Future.value(Right(seasonSnapshot(coins: 1)));
    });
    SharedPreferences.setMockInitialValues({});
    final cubit = SeasonCubit(repository: repository, users: SwitchableUser());

    final second = cubit.sync();
    await Future<void>.delayed(Duration.zero);
    expect(calls, 1);

    first.complete(Right(seasonSnapshot(coins: 5)));
    await second;

    expect(calls, 2);
    expect(cubit.state.snapshot!.coins, 1);
    await cubit.close();
  });

  test('an answer for the previous account is dropped', () async {
    final slow = Completer<Either<SeasonFailure, SeasonSnapshot>>();
    final user = SwitchableUser();
    var first = true;
    final repository = FakeSeasonRepository(() {
      if (first) {
        first = false;
        return slow.future;
      }
      return Future.value(Right(seasonSnapshot(coins: 7)));
    });
    final cubit = SeasonCubit(repository: repository, users: user);
    await Future<void>.delayed(Duration.zero);

    user.switchTo('u2');
    await Future<void>.delayed(Duration.zero);
    slow.complete(Right(seasonSnapshot(coins: 999)));
    await Future<void>.delayed(Duration.zero);
    await cubit.sync();

    expect(cubit.state.snapshot!.coins, 7);
    expect(cubit.snapshotFor('u1'), isNull);
    expect(cubit.snapshotFor('u2')!.coins, 7);
    await cubit.close();
  });

  test('signing out drops the snapshot', () async {
    final user = SwitchableUser();
    final cubit = await loadedSeason(
      FakeSeasonRepository.answering(seasonSnapshot()),
      users: user,
    );

    user.switchTo(null);
    await Future<void>.delayed(Duration.zero);

    expect(cubit.state.isAvailable, isFalse);
    expect(cubit.ownsAvatar('a50'), isFalse);
    await cubit.close();
  });

  group('buying', () {
    test('sends the price the player saw and takes the new snapshot', () async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot())
        ..save = (() async =>
            Right(seasonSnapshot(coins: 76, owned: {'mummy', 'hippo'})));
      final cubit = await loadedSeason(repository);
      final hippo = cubit.state.snapshot!.season('pharaohs')!.item('hippo')!;

      final refusal = await cubit.buy(hippo);

      expect(refusal, isNull);
      expect(repository.bought, [('hippo', 90)]);
      expect(cubit.state.snapshot!.coins, 76);
      expect(cubit.ownsAvatar('a51'), isTrue);
      await cubit.close();
    });

    test('a refusal is returned and changes nothing', () async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot())
        ..save = (() =>
            FakeSeasonRepository.refusing(SeasonRefusal.notEnoughCoins));
      final cubit = await loadedSeason(repository);
      final pyramid = cubit.state.snapshot!
          .season('pharaohs')!
          .item('pyramid')!;

      expect(await cubit.buy(pyramid), SeasonRefusal.notEnoughCoins);
      expect(cubit.state.snapshot!.coins, 166);
      expect(cubit.state.isSaving, isFalse);
      await cubit.close();
    });

    test('a changed price reloads to show the new one', () async {
      final repository = FakeSeasonRepository.answering(
        seasonSnapshot(mummyPrice: 90),
      );
      repository.save = () =>
          FakeSeasonRepository.refusing(SeasonRefusal.priceChanged);
      final cubit = await loadedSeason(repository);
      final syncs = repository.syncs;
      final mummy = cubit.state.snapshot!.season('pharaohs')!.item('mummy')!;

      expect(await cubit.buy(mummy), SeasonRefusal.priceChanged);
      await Future<void>.delayed(Duration.zero);
      await cubit.sync();

      expect(repository.syncs, greaterThan(syncs));
      await cubit.close();
    });

    test('an item that is not sold is never sent', () async {
      final repository = FakeSeasonRepository.answering(seasonSnapshot());
      final cubit = await loadedSeason(repository);
      final cat = cubit.state.snapshot!.season('pharaohs')!.item('cat')!;

      expect(await cubit.buy(cat), SeasonRefusal.itemNotFound);
      expect(repository.bought, isEmpty);
      await cubit.close();
    });
  });

  group('the new day', () {
    test('asks again on the first resume of a new Cairo day only', () async {
      var phone = DateTime.utc(2027, 1, 20, 18);
      final repository = FakeSeasonRepository.answering(
        seasonSnapshot(now: DateTime.utc(2027, 1, 20, 18)),
      );
      final cubit = await loadedSeason(repository, now: () => phone);
      final syncs = repository.syncs;

      // Four hours later it is 22:00Z: midnight in Cairo, a new day.
      phone = phone.add(const Duration(hours: 3, minutes: 59));
      cubit.onResume();
      expect(repository.syncs, syncs);

      phone = phone.add(const Duration(minutes: 1));
      cubit.onResume();
      await Future<void>.delayed(Duration.zero);
      expect(repository.syncs, syncs + 1);
      await cubit.close();
    });

    test('uses the server day, not the date of the phone', () async {
      // The phone says it is already a year later: only elapsed time counts.
      var phone = DateTime.utc(2028, 1, 1, 12);
      final repository = FakeSeasonRepository.answering(seasonSnapshot());
      final cubit = await loadedSeason(repository, now: () => phone);
      final syncs = repository.syncs;

      phone = phone.add(const Duration(minutes: 30));
      cubit.onResume();

      expect(repository.syncs, syncs);
      await cubit.close();
    });
  });

  group('what the player is told', () {
    test('road prizes queue a celebration, daily coins do not', () async {
      final repository = _earningOnce(
        const SeasonDelta(
          coins: 15,
          steps: 2,
          milestones: [SeasonMilestone(seasonId: 'pharaohs', step: 7)],
        ),
      );
      final cubit = await loadedSeason(repository);

      expect(cubit.state.celebrations, [
        const SeasonCelebration.milestone('pharaohs', 7),
      ]);
      expect(cubit.state.unseenCoins, 15);
      expect(cubit.state.unseenSteps, 2);

      cubit.acknowledgeCelebration();
      cubit.acknowledgeGains();
      expect(cubit.state.celebrations, isEmpty);
      expect(cubit.state.unseenCoins, 0);
      await cubit.close();
    });

    test('a plain day has no celebration', () async {
      final repository = _earningOnce(const SeasonDelta(coins: 3, steps: 1));
      final cubit = await loadedSeason(repository);

      expect(cubit.state.celebrations, isEmpty);
      expect(cubit.state.unseenCoins, 3);
      await cubit.close();
    });

    test('the legendary is shown once, also after a restart', () async {
      final repository = FakeSeasonRepository.answering(
        seasonSnapshot(owned: {'mummy', 'cat'}),
      );
      final cubit = await loadedSeason(repository);
      expect(cubit.state.celebrations, [
        const SeasonCelebration.legendary('pharaohs', 'cat'),
      ]);

      await cubit.sync();
      expect(cubit.state.celebrations, hasLength(1));

      cubit.acknowledgeCelebration();
      await Future<void>.delayed(Duration.zero);
      await cubit.close();

      final again = SeasonCubit(
        repository: repository,
        users: SwitchableUser(),
      );
      await again.sync();
      expect(again.state.celebrations, isEmpty);
      await again.close();
    });
  });
}
