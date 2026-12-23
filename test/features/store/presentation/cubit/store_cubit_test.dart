import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';

import '../../fake_avatar_trial_service.dart';

const pack = StoreProduct.avatarPack01;
const offer = StoreOffer(
  product: pack,
  price: 'Test',
  rawPrice: 0,
  currencyCode: '',
);
const available = StoreSnapshot(offers: {pack: offer});
const failed = StoreOutcome(pack, StoreOutcomeKind.failed);

void main() {
  late _Store service;
  late _Analytics analytics;
  late StoreCubit cubit;

  setUp(() {
    service = _Store();
    analytics = _Analytics();
    cubit = StoreCubit(service: service, analytics: analytics);
  });

  tearDown(() async {
    if (!cubit.isClosed) await cubit.close();
    await service.dispose();
  });

  test(
    'seeds from current ownership and forwards service snapshot changes',
    () async {
      expect(cubit.state.snapshot, available);
      service.update(available.copyWith(owned: {pack}));
      await _flush();
      expect(cubit.state.snapshot.owned, {pack});
    },
  );

  group('pack bought after a trial', () {
    const purchased = StoreOutcome(pack, StoreOutcomeKind.purchased);
    const animals = StoreOutcome(
      StoreProduct.avatarPack02,
      StoreOutcomeKind.purchased,
    );

    Future<StoreCubit> withTried(Set<String> tried) async {
      final trial = FakeAvatarTrialService(
        initial: AvatarTrialSnapshot(ready: true, tried: tried),
      );
      final made = StoreCubit(
        service: service,
        analytics: analytics,
        trialService: trial,
      );
      addTearDown(made.close);
      return made;
    }

    List<String> bought() => [
      for (final event in analytics.events)
        if (event.name == 'avatar_pack_bought_after_trial')
          '${event.params['product']}',
    ];

    test('is reported with the pack id only', () async {
      await withTried({'a30'});
      service.results.add(purchased);
      await _flush();
      expect(bought(), [pack.id]);
    });

    test('the Party Pass counts when either pack had a tried avatar', () async {
      await withTried({'a40'});
      service.results.add(
        const StoreOutcome(StoreProduct.partyPass, StoreOutcomeKind.purchased),
      );
      await _flush();
      expect(bought(), [StoreProduct.partyPass.id]);
    });

    test('not for another pack, a failed purchase or nothing tried', () async {
      await withTried({'a30'});
      service.results
        ..add(animals)
        ..add(failed)
        ..add(const StoreOutcome(pack, StoreOutcomeKind.pending))
        ..add(
          const StoreOutcome(
            StoreProduct.removeAds,
            StoreOutcomeKind.purchased,
          ),
        );
      await _flush();
      expect(bought(), isEmpty);
    });

    test('nothing tried: no event; no trial service: no event', () async {
      await withTried({});
      service.results.add(purchased);
      await _flush();
      // The plain cubit of the other tests has no trial service at all.
      expect(bought(), isEmpty);
    });
  });

  test(
    'tracks opening, forwards eligible buy and sequences identical outcomes',
    () async {
      cubit.trackOpened(StoreSource.settings);
      await cubit.buy(pack);
      expect(service.buys, [pack]);
      service.results.add(failed);
      service.results.add(failed);
      await _flush();
      expect(cubit.state.outcomeSeq, 2);
      expect(cubit.state.outcome, failed);
      expect(analytics.events.map((event) => event.name), [
        'store_opened',
        'store_checkout_started',
        'store_checkout_ended',
        'store_checkout_ended',
      ]);
      expect(analytics.events.map((event) => event.params), [
        {'source': 'settings'},
        {'product': pack.id},
        {'product': pack.id, 'result': 'failed'},
        {'product': pack.id, 'result': 'failed'},
      ]);
    },
  );

  test(
    'buy checks current service snapshot and skips invalid attempts',
    () async {
      for (final snapshot in [
        available.copyWith(owned: {StoreProduct.partyPass}),
        available.copyWith(pending: {pack}),
        available.copyWith(buying: () => StoreProduct.removeAds),
        const StoreSnapshot(),
      ]) {
        service.current = snapshot;
        await cubit.buy(pack);
      }
      expect(service.buys, isEmpty);
      expect(analytics.events, isEmpty);
    },
  );

  test(
    'restore serializes requests and sequences both failed and successful replies',
    () async {
      final first = cubit.restore();
      expect(cubit.state.restoring, isTrue);
      await cubit.restore();
      expect(service.restores, 1);
      service.restored.complete(false);
      await first;
      expect(cubit.state.restoring, isFalse);
      expect(cubit.state.restored, isFalse);
      expect(cubit.state.restoreSeq, 1);

      service.restored = Completer<bool>();
      final second = cubit.restore();
      service.restored.complete(true);
      await second;
      expect(cubit.state.restored, isTrue);
      expect(cubit.state.restoreSeq, 2);
    },
  );

  test(
    'close cancels subscriptions and an in-flight restore can finish safely',
    () async {
      final restoring = cubit.restore();
      await cubit.close();
      expect(service.snapshots.hasListener, isFalse);
      expect(service.results.hasListener, isFalse);
      service.restored.complete(true);
      await restoring;
      expect(cubit.state.restoreSeq, 0);
    },
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

class _Store implements StoreService {
  @override
  StoreSnapshot current = available;
  final snapshots = StreamController<StoreSnapshot>.broadcast();
  final results = StreamController<StoreOutcome>.broadcast();
  final buys = <StoreProduct>[];
  int restores = 0;
  Completer<bool> restored = Completer<bool>();

  void update(StoreSnapshot snapshot) {
    current = snapshot;
    snapshots.add(snapshot);
  }

  @override
  Stream<StoreSnapshot> get changes => snapshots.stream;

  @override
  Stream<StoreOutcome> get outcomes => results.stream;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> buy(StoreProduct product) async => buys.add(product);

  @override
  Future<bool> restore() {
    restores++;
    return restored.future;
  }

  @override
  Future<void> dispose() async {
    await snapshots.close();
    await results.close();
  }
}

class _Analytics implements AnalyticsService {
  final events = <AnalyticsEvent>[];

  @override
  Future<void> log(AnalyticsEvent event) async => events.add(event);
}
