import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';

import '../../../helpers/recording_analytics.dart';
import '../cups_test_data.dart';

void main() {
  group('CupsCubit', () {
    late FakeCupsRepository repository;
    late RecordingAnalytics analytics;
    late CupsCubit cubit;
    final first = sampleMyCups();
    final second = sampleMyCups(
      running: [
        cupSummaryJson(overrides: {'id': 'cup-2', 'name': 'Saturday'}),
      ],
    );

    setUp(() {
      repository = FakeCupsRepository();
      analytics = RecordingAnalytics();
      cubit = CupsCubit(repository: repository, analytics: analytics);
      addTearDown(cubit.close);
    });

    test('loads my cups', () async {
      final load = cubit.load();
      expect(cubit.state.isLoading, isTrue);
      expect(cubit.state.data, isNull);

      repository.myCups.pending.single.complete(Right(first));
      await load;

      expect(cubit.state.data, first);
      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.loadError, isNull);
    });

    test(
      'a reload keeps the list on screen until the new one arrives',
      () async {
        final firstLoad = cubit.load();
        repository.myCups.pending.last.complete(Right(first));
        await firstLoad;

        final reload = cubit.load();
        expect(cubit.state.isLoading, isTrue);
        expect(cubit.state.data, first);

        repository.myCups.pending.last.complete(Right(second));
        await reload;
        expect(cubit.state.data, second);
      },
    );

    test('a failed reload keeps the list and reports the code', () async {
      final firstLoad = cubit.load();
      repository.myCups.pending.last.complete(Right(first));
      await firstLoad;

      final reload = cubit.load();
      repository.myCups.pending.last.complete(failed(AppErrorCode.network));
      await reload;

      expect(cubit.state.data, first);
      expect(cubit.state.loadError, AppErrorCode.network);
      expect(cubit.state.isLoading, isFalse);
    });

    test('a failed first load has no list, only the code', () async {
      final load = cubit.load();
      repository.myCups.pending.last.complete(failed(AppErrorCode.network));
      await load;
      expect(cubit.state.data, isNull);
      expect(cubit.state.loadError, AppErrorCode.network);
    });

    test('the next load clears the error', () async {
      var load = cubit.load();
      repository.myCups.pending.last.complete(failed(AppErrorCode.network));
      await load;
      load = cubit.load();
      expect(cubit.state.loadError, isNull);
      repository.myCups.pending.last.complete(Right(first));
      await load;
      expect(cubit.state.loadError, isNull);
    });

    test('an older answer never replaces a newer one', () async {
      final slow = cubit.load();
      final fast = cubit.load();
      repository.myCups.pending[1].complete(Right(second));
      await fast;
      repository.myCups.pending[0].complete(Right(first));
      await slow;
      expect(cubit.state.data, second);
    });

    test('create returns the id, tracks once and reloads', () async {
      repository.myCups.answer = Right(first);
      final create = cubit.create('Friday');
      expect(cubit.state.isBusy, isTrue);

      repository.create.pending.single.complete(const Right('new'));
      final result = await create;

      expect(result.getOrElse(() => ''), 'new');
      expect(cubit.state.isBusy, isFalse);
      expect(analytics.names, ['cup_created']);
      expect(repository.log, ['create:Friday', 'myCups']);
    });

    test('join returns the id, tracks once and reloads', () async {
      repository.myCups.answer = Right(first);
      repository.join.answer = const Right('c9');

      final result = await cubit.join('abcd-2345');

      expect(result.getOrElse(() => ''), 'c9');
      expect(analytics.names, ['cup_joined']);
      expect(repository.log, ['join:abcd-2345', 'myCups']);
    });

    test('a failed create reports the code and tracks nothing', () async {
      repository.create.answer = failed(AppErrorCode.cupLimitReached);

      final result = await cubit.create('Friday');

      expect(
        result.fold((f) => f.code, (_) => null),
        AppErrorCode.cupLimitReached,
      );
      expect(cubit.state.isBusy, isFalse);
      expect(analytics.events, isEmpty);
      expect(repository.log, ['create:Friday']);
    });

    test('a failed join reports the code', () async {
      repository.join.answer = failed(AppErrorCode.cupNotFound);
      final result = await cubit.join('x');
      expect(result.fold((f) => f.code, (_) => null), AppErrorCode.cupNotFound);
      expect(analytics.events, isEmpty);
    });

    test('a second tap while busy is a duplicate, not a second call', () async {
      repository.myCups.answer = Right(first);
      final create = cubit.create('Friday');
      final again = await cubit.create('Friday');
      final joinNow = await cubit.join('abcd');

      expect(
        again.fold((f) => f.code, (_) => null),
        AppErrorCode.duplicateAction,
      );
      expect(
        joinNow.fold((f) => f.code, (_) => null),
        AppErrorCode.duplicateAction,
      );
      repository.create.pending.single.complete(const Right('new'));
      await create;

      expect(repository.log.where((l) => l.startsWith('create')), hasLength(1));
      expect(repository.log.where((l) => l.startsWith('join')), isEmpty);
      expect(analytics.names, ['cup_created']);
    });

    test('closed during a call: no emit, no error, still counted', () async {
      final create = cubit.create('Friday');
      await cubit.close();
      repository.create.pending.single.complete(const Right('new'));

      final result = await create;

      expect(result.isRight(), isTrue);
      // The server did create it, so it is still tracked.
      expect(analytics.names, ['cup_created']);
      // No reload on a closed cubit.
      expect(repository.log, ['create:Friday']);
    });

    test('closed during a load: the answer is dropped', () async {
      final load = cubit.load();
      await cubit.close();
      repository.myCups.pending.single.complete(Right(first));
      await load;
      expect(cubit.state.data, isNull);
    });

    test('load on a closed cubit does nothing', () async {
      await cubit.close();
      await cubit.load();
      expect(repository.log, isEmpty);
    });

    test('a create on a closed cubit is a duplicate', () async {
      await cubit.close();
      final result = await cubit.create('Friday');
      expect(result.isLeft(), isTrue);
      expect(repository.log, isEmpty);
    });
  });

  group('CupCubit', () {
    late FakeCupsRepository repository;
    late RecordingAnalytics analytics;
    late CupCubit cubit;
    final first = sampleCup();
    final second = sampleCup(overrides: {'games': 4});

    setUp(() {
      repository = FakeCupsRepository();
      analytics = RecordingAnalytics();
      cubit = CupCubit(
        repository: repository,
        cupId: 'cup-1',
        analytics: analytics,
      );
      addTearDown(cubit.close);
    });

    test('loads the cup it was made for', () async {
      final load = cubit.load();
      expect(cubit.state.isLoading, isTrue);
      repository.cup.pending.single.complete(Right(first));
      await load;

      expect(cubit.state.cup, first);
      expect(repository.log, ['cup:cup-1']);
    });

    test('tracks "viewed" once per call and never an id', () {
      cubit.trackViewed();
      expect(analytics.names, ['cup_viewed']);
      expect(analytics.events.single.params, isEmpty);
    });

    test('a reload keeps the cup, a failed one too', () async {
      var load = cubit.load();
      repository.cup.pending.last.complete(Right(first));
      await load;

      load = cubit.load();
      expect(cubit.state.cup, first);
      repository.cup.pending.last.complete(Right(second));
      await load;
      expect(cubit.state.cup, second);

      load = cubit.load();
      repository.cup.pending.last.complete(failed(AppErrorCode.network));
      await load;
      expect(cubit.state.cup, second);
      expect(cubit.state.loadError, AppErrorCode.network);
    });

    test('not found on the first load leaves only the code', () async {
      final load = cubit.load();
      repository.cup.pending.last.complete(failed(AppErrorCode.cupNotFound));
      await load;
      expect(cubit.state.cup, isNull);
      expect(cubit.state.loadError, AppErrorCode.cupNotFound);
    });

    test('leaving succeeds with null and calls the server once', () async {
      repository.leave.answer = const Right(null);
      expect(await cubit.leave(), isNull);
      expect(repository.log, ['leave:cup-1']);
      expect(cubit.state.isLeaving, isFalse);
    });

    test('leaving shows as busy and ignores a second tap', () async {
      final leave = cubit.leave();
      expect(cubit.state.isLeaving, isTrue);
      expect(await cubit.leave(), AppErrorCode.duplicateAction);

      repository.leave.pending.single.complete(const Right(null));
      expect(await leave, isNull);
      expect(repository.log, ['leave:cup-1']);
    });

    test('a failed leave returns the code and can be tried again', () async {
      repository.leave.answer = failed(AppErrorCode.network);
      expect(await cubit.leave(), AppErrorCode.network);
      expect(cubit.state.isLeaving, isFalse);

      repository.leave.answer = const Right(null);
      expect(await cubit.leave(), isNull);
      expect(repository.log, ['leave:cup-1', 'leave:cup-1']);
    });

    test('a load that started before leaving does not come back', () async {
      final load = cubit.load();
      repository.leave.answer = const Right(null);
      await cubit.leave();
      repository.cup.pending.single.complete(Right(first));
      await load;
      expect(cubit.state.cup, isNull);
    });

    test('closed during leave: nothing is emitted', () async {
      final leave = cubit.leave();
      await cubit.close();
      repository.leave.pending.single.complete(const Right(null));
      expect(await leave, isNull);
    });

    test('closed during a load: the answer is dropped', () async {
      final load = cubit.load();
      await cubit.close();
      repository.cup.pending.single.complete(Right(first));
      await load;
      expect(cubit.state.cup, isNull);
    });

    test('load and leave on a closed cubit do nothing', () async {
      await cubit.close();
      await cubit.load();
      expect(await cubit.leave(), AppErrorCode.duplicateAction);
      expect(repository.log, isEmpty);
    });
  });
}
