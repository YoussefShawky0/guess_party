import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/google_avatar_trial_service.dart';
import 'package:guess_party/core/data/google_interstitial_ad_service.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

const _allowed = StoreSnapshot(ownership: OwnershipStatus.confirmed);
const _empty = AvatarTrialSnapshot(ready: true);
const _pack = StoreProduct.avatarPack01;
const _pass = StoreProduct.partyPass;
const _removeAds = StoreProduct.removeAds;
const _day = Duration(hours: 24);
const _clockTimeout = Duration(seconds: 2);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late _Users users;
  late _Store store;
  late _Consent consent;
  late _Storage storage;
  late _ServerClock clock;
  late _RewardedGateway gateway;
  late MobileAdsCoordinator coordinator;
  late GoogleAvatarTrialService service;
  late DateTime now;
  late Completer<void> sdkReady;
  late int sdkStarts;

  GoogleAvatarTrialService makeService({
    String unit = 'rewarded',
    WidgetsBinding? binding,
    Duration loadTimeout = const Duration(seconds: 10),
    Duration clockTimeout = _clockTimeout,
  }) => GoogleAvatarTrialService(
    adUnitId: unit,
    consent: consent,
    store: store,
    users: users,
    serverClock: clock,
    ads: gateway,
    storage: storage,
    coordinator: coordinator,
    now: () => now,
    binding: binding,
    loadTimeout: loadTimeout,
    clockTimeout: clockTimeout,
  );

  setUp(() {
    now = DateTime.utc(2026, 12, 23, 12);
    sdkReady = Completer<void>()..complete();
    sdkStarts = 0;
    coordinator = MobileAdsCoordinator.withSdk(
      configure: (_) async {},
      initialize: () {
        sdkStarts++;
        return sdkReady.future;
      },
    );
    users = _Users('first');
    store = _Store();
    consent = _Consent();
    storage = _Storage();
    clock = _ServerClock();
    gateway = _RewardedGateway();
    service = makeService();
  });

  tearDown(() async {
    await service.dispose();
    await users.controller.close();
  });

  test(
    'initialization only reads storage and waits for the account to load',
    () async {
      final pending = Completer<AvatarTrialSnapshot>();
      storage.reads['first'] = pending.future;
      final events = <AvatarTrialSnapshot>[];
      service.changes.listen(events.add);
      final started = service.initialize();
      expect(service.initialize(), same(started));
      expect(service.current.ready, isFalse);
      expect(service.canOffer('a25'), isFalse);
      expect(await service.watch('a25'), AvatarTrialResult.unavailable);
      pending.complete(_empty);
      await started;
      await _flush();
      expect(service.current, _empty);
      expect(events.last, _empty);
      expect(consent.calls, 0);
      expect(sdkStarts, 0);
      expect(gateway.loads, 0);
    },
  );

  test(
    'changes reload the signed-in account and discard stale reads',
    () async {
      final first = Completer<AvatarTrialSnapshot>();
      storage.reads['first'] = first.future;
      final events = <AvatarTrialSnapshot>[];
      service.changes.listen(events.add);
      final initializing = service.initialize();
      users.setUser(null);
      await _flush();
      expect(events.last, _empty);
      expect(service.canOffer('a25'), isFalse);

      final guest = Completer<AvatarTrialSnapshot>();
      storage.reads['guest'] = guest.future;
      users.setUser('guest');
      await _flush();
      expect(events.last.ready, isFalse);
      guest.complete(const AvatarTrialSnapshot(ready: true, tried: {'a37'}));
      await _flush();
      first.complete(const AvatarTrialSnapshot(ready: true, tried: {'a25'}));
      await initializing;
      expect(events.last.tried, {'a37'});
      expect(service.canOffer('a25'), isTrue);
      expect(service.canOffer('a37'), isFalse);

      users.setUser('first');
      await _flush();
      expect(events.last.tried, {'a25'});
      expect(storage.loadOrder, ['first', 'guest', 'first']);
    },
  );

  test('failed read is empty and an empty ad unit disables offers', () async {
    storage.reads['first'] = Future.error(StateError('read failed'));
    await service.initialize();
    expect(service.current, _empty);
    expect(service.canOffer('a25'), isTrue);
    await service.dispose();
    storage.reads.clear();
    service = makeService(unit: '');
    await service.initialize();
    expect(service.canOffer('a25'), isFalse);
  });

  test('offer requires an untried paid avatar in an eligible pack', () async {
    await service.initialize();
    expect(service.canOffer('a01'), isFalse);
    expect(service.canOffer('unknown'), isFalse);
    // Season avatars are earned or bought with coins, never tried.
    for (final id in AvatarCatalog.seasonIds) {
      expect(service.canOffer(id), isFalse, reason: id);
    }
    for (final snapshot in [
      const StoreSnapshot(),
      _allowed.copyWith(owned: {_pack}),
      _allowed.copyWith(owned: {_pass}),
      _allowed.copyWith(pending: {_pack}),
      _allowed.copyWith(pending: {_pass}),
      _allowed.copyWith(buying: () => _pack),
      _allowed.copyWith(buying: () => _pass),
    ]) {
      store.current = snapshot;
      expect(service.canOffer('a25'), isFalse, reason: '$snapshot');
    }
    store.current = _allowed.copyWith(
      ownership: OwnershipStatus.cached,
      owned: {_removeAds},
      buying: () => StoreProduct.avatarPack02,
    );
    expect(service.canOffer('a25'), isTrue);
    expect(service.canOffer('a37'), isFalse);
  });

  test('consent, SDK start and loading are single flight', () async {
    await service.dispose();
    const timeout = Duration(milliseconds: 300);
    service = makeService(loadTimeout: timeout);
    final answer = Completer<bool>();
    consent.answer = answer.future;
    final loaded = _Rewarded();
    await service.initialize();
    final result = service.watch('a25');
    await Future<void>.delayed(timeout + const Duration(milliseconds: 20));
    expect(consent.calls, 1);
    expect(sdkStarts, 0);
    expect(gateway.loads, 0);
    expect(await service.watch('a26'), AvatarTrialResult.unavailable);

    sdkReady = Completer<void>();
    answer.complete(true);
    await _flush();
    expect(sdkStarts, 1);
    expect(gateway.loads, 0);
    sdkReady.complete();
    await _flush();
    expect(gateway.loads, 1);
    expect(gateway.lastUnit, 'rewarded');
    gateway.loaded.complete(loaded);
    await _flush();
    expect(loaded.shows, 1);
    expect(storage.writes, isEmpty);
    loaded.close!();
    expect(await result, AvatarTrialResult.dismissed);
    loaded.earn!();
    expect(storage.writes, isEmpty);
    expect(loaded.disposals, 1);
    expect(coordinator.isShowing, isFalse);
    expect(service.canOffer('a25'), isTrue);
  });

  test('denied consent never starts the SDK or requests an ad', () async {
    await service.initialize();
    consent.answer = Future.value(false);
    expect(await service.watch('a25'), AvatarTrialResult.unavailable);
    expect(sdkStarts, 0);
    expect(gateway.loads, 0);
  });

  test('loading times out and disposes a late ad', () async {
    await service.dispose();
    service = makeService(loadTimeout: const Duration(milliseconds: 20));
    await service.initialize();
    final result = service.watch('a25');
    expect(
      await result.timeout(const Duration(seconds: 2)),
      AvatarTrialResult.unavailable,
    );
    expect(gateway.loads, 1);
    final lateAd = _Rewarded();
    gateway.loaded.complete(lateAd);
    await _flush();
    expect(lateAd.disposals, 1);
    expect(lateAd.shows, 0);
  });

  test('an ad the player walked away from is never shown', () async {
    await service.initialize();
    var left = false;
    final result = service.watch('a25', isCancelled: () => left);
    await _flush();
    expect(gateway.loads, 1);
    left = true;
    final ad = _Rewarded();
    gateway.loaded.complete(ad);
    expect(await result, AvatarTrialResult.dismissed);
    await _flush();
    expect(ad.shows, 0);
    expect(ad.disposals, 1);
    expect(coordinator.isShowing, isFalse);
    expect(service.canOffer('a25'), isTrue, reason: 'nothing was used up');
  });

  test(
    'ad load failure returns unavailable and permits another watch',
    () async {
      await service.initialize();
      final result = service.watch('a25');
      await _flush();
      gateway.loaded.completeError(StateError('no fill'));
      expect(await result, AvatarTrialResult.unavailable);
      gateway.loaded = Completer<LoadedRewardedAd>();
      final retry = service.watch('a25');
      await _flush();
      expect(gateway.loads, 2);
      final ad = _Rewarded();
      gateway.loaded.complete(ad);
      await _flush();
      ad.close!();
      expect(await retry, AvatarTrialResult.dismissed);
    },
  );

  for (final changeAccount in [false, true]) {
    test(
      'rechecks account and pack eligibility before show ($changeAccount)',
      () async {
        await service.initialize();
        final result = service.watch('a25');
        await _flush();
        if (changeAccount) {
          users.setUser('second');
          await _flush();
        } else {
          store.current = _allowed.copyWith(buying: () => _pack);
        }
        final loaded = _Rewarded();
        gateway.loaded.complete(loaded);
        expect(await result, AvatarTrialResult.unavailable);
        expect(loaded.shows, 0);
        expect(loaded.disposals, 1);
      },
    );
  }

  for (final throwsOnShow in [false, true]) {
    test('show failure releases the slot ($throwsOnShow)', () async {
      await service.initialize();
      final ad = _Rewarded()..throwsOnShow = throwsOnShow;
      final result = service.watch('a25');
      gateway.loaded.complete(ad);
      await _flush();
      if (!throwsOnShow) {
        expect(coordinator.isShowing, isTrue);
        ad.fail!();
      }
      expect(await result, AvatarTrialResult.unavailable);
      expect(coordinator.isShowing, isFalse);
      expect(ad.disposals, 1);
      expect(storage.writes, isEmpty);
    });
  }

  test(
    'one reward immediately saves device time, then corrects with server time',
    () async {
      final serverTime = Completer<DateTime>();
      clock.answer = () {
        expect(storage.writes.single.$2.active!.expiresAt, now.add(_day));
        return serverTime.future;
      };
      await service.initialize();
      final changes = <AvatarTrialSnapshot>[];
      service.changes.listen(changes.add);
      final loaded = _Rewarded();
      final result = service.watch('a25');
      gateway.loaded.complete(loaded);
      await _flush();
      loaded.earn!();
      loaded.earn!();
      expect(storage.writes.length, 1);
      expect(storage.writes.single.$1, 'first');
      expect(service.current.active!.expiresAt, now.add(_day));
      expect(service.current.tried, {'a25'});
      expect(service.canOffer('a26'), isFalse);
      store.current = _allowed.copyWith(owned: {_pack});
      expect(service.current.isActive('a25'), isTrue);
      loaded.close!();
      expect(await result, AvatarTrialResult.earned);
      expect(changes.single.isActive('a25'), isTrue);

      final corrected = now.add(const Duration(minutes: 8));
      serverTime.complete(corrected);
      await _flush();
      expect(storage.writes.length, 2);
      expect(storage.writes.last.$2.active!.expiresAt, corrected.add(_day));
      expect(service.current.active!.expiresAt, corrected.add(_day));
      expect(changes.last.active!.expiresAt, corrected.add(_day));
    },
  );

  for (final switchBeforeReward in [false, true]) {
    test(
      'account change preserves only the original grant ($switchBeforeReward)',
      () async {
        await service.initialize();
        final ad = _Rewarded();
        final result = service.watch('a25');
        gateway.loaded.complete(ad);
        await _flush();
        if (switchBeforeReward) users.setUser('second');
        ad.earn!();
        if (!switchBeforeReward) users.setUser('second');
        ad.close!();
        expect(await result, AvatarTrialResult.unavailable);
        await _flush();
        expect(storage.writes.single.$1, 'first');
        expect(service.current, _empty);
        users.setUser('first');
        await _flush();
        expect(service.current.isActive('a25'), isTrue);
      },
    );
  }

  test(
    'a failed write earns a session-only trial that survives account switching',
    () async {
      storage.failWrites = true;
      await service.initialize();
      final ad = _Rewarded();
      final result = service.watch('a25');
      gateway.loaded.complete(ad);
      await _flush();
      ad.earn!();
      ad.close!();
      expect(await result, AvatarTrialResult.earned);
      expect(service.current.isActive('a25'), isTrue);
      users.setUser(null);
      await _flush();
      expect(service.current, _empty);
      users.setUser('first');
      await _flush();
      expect(service.current.isActive('a25'), isTrue);
      expect(storage.saved, isEmpty);
    },
  );

  test(
    'a slow server cannot delay the first save or overwrite it later',
    () async {
      await service.dispose();
      const timeout = Duration(milliseconds: 20);
      service = makeService(clockTimeout: timeout);
      final serverTime = Completer<DateTime>();
      clock.answer = () => serverTime.future;
      await service.initialize();
      final ad = _Rewarded();
      final result = service.watch('a25');
      gateway.loaded.complete(ad);
      await _flush();
      ad.earn!();
      expect(storage.writes.single.$2.active!.expiresAt, now.add(_day));
      ad.close!();
      expect(await result, AvatarTrialResult.earned);
      await Future<void>.delayed(timeout);
      serverTime.complete(now.add(const Duration(hours: 1)));
      await _flush();
      expect(storage.writes.length, 1);
    },
  );

  test('timer expires the active trial and retains the tried id', () async {
    final expiresAt = now.add(const Duration(milliseconds: 20));
    storage.saved['first'] = _trial(expiresAt);
    final expired = service.changes.firstWhere(
      (snapshot) => snapshot.ready && snapshot.active == null,
    );
    await service.initialize();
    now = expiresAt;
    expect((await expired.timeout(const Duration(seconds: 2))).tried, {'a25'});
    expect(service.canOffer('a25'), isFalse);
    expect(service.canOffer('a26'), isTrue);
  });

  test('resume and current expire trials even with a sleeping timer', () async {
    await service.dispose();
    service = makeService(binding: binding);
    storage.saved['first'] = _trial(now.add(_day));
    storage.saved['second'] = _trial(now.add(_day));
    final events = <AvatarTrialSnapshot>[];
    service.changes.listen(events.add);
    await service.initialize();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = now.add(_day);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await _flush();
    expect(events.last.active, isNull);

    now = now.subtract(_day);
    users.setUser('second');
    await _flush();
    expect(events.last.isActive('a25'), isTrue);
    now = now.add(_day);
    expect(service.current.active, isNull);
    await _flush();
    expect(events.last.active, isNull);
  });

  test(
    'both formats share one SDK start and cannot overlap full-screen ads',
    () async {
      sdkReady = Completer<void>();
      final interstitialAd = _Interstitial();
      final interstitialGateway = _InterstitialGateway(
        coordinator,
        interstitialAd,
      );
      final policy = _Policy();
      final interstitial = GoogleInterstitialAdService(
        adUnitId: 'interstitial',
        consent: consent,
        store: store,
        gateway: interstitialGateway,
        coordinator: coordinator,
        policy: policy,
      );
      addTearDown(interstitial.dispose);
      await service.initialize();
      final starting = interstitial.initialize();
      final rewarded = _Rewarded();
      gateway.loaded.complete(rewarded);
      final watching = service.watch('a25');
      await _flush();
      expect(sdkStarts, 1);
      expect(gateway.loads, 0);
      expect(interstitialGateway.loads, 0);

      sdkReady.complete();
      await starting;
      await _flush();
      expect(rewarded.shows, 1);
      await interstitial.showAfterGameIfReady();
      expect(interstitialAd.shows, 0);
      expect(interstitial.hasShownAd, isFalse);
      expect(policy.counts, [1]);

      rewarded.close!();
      expect(await watching, AvatarTrialResult.dismissed);
      final showing = interstitial.showAfterGameIfReady();
      expect(policy.counts, [1, 2]);
      expect(interstitialAd.shows, 1);
      expect(await service.watch('a25'), AvatarTrialResult.unavailable);
      expect(gateway.loads, 1);
      interstitialAd.onClosed!();
      await showing;
      expect(coordinator.isShowing, isFalse);
      expect(interstitial.hasShownAd, isFalse);
    },
  );

  test(
    'a rewarded load is discarded if another ad opens before it is ready',
    () async {
      await service.initialize();
      final result = service.watch('a25');
      await _flush();
      final release = coordinator.tryAcquire()!;
      final ad = _Rewarded();
      gateway.loaded.complete(ad);
      expect(await result, AvatarTrialResult.unavailable);
      expect(ad.shows, 0);
      expect(ad.disposals, 1);
      expect(coordinator.isShowing, isTrue);
      release();
    },
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

AvatarTrialSnapshot _trial(DateTime expiresAt) => AvatarTrialSnapshot(
  ready: true,
  active: AvatarTrial(avatarId: 'a25', expiresAt: expiresAt),
  tried: const {'a25'},
);

class _Users implements CurrentUserSource {
  _Users(this.currentUserId);

  @override
  String? currentUserId;
  final controller = StreamController<String?>.broadcast();

  @override
  Stream<String?> get userIdChanges => controller.stream;

  void setUser(String? id) {
    currentUserId = id;
    controller.add(id);
  }
}

class _Store extends DisabledStoreService {
  @override
  StoreSnapshot current = _allowed;
}

class _Consent extends NoAdConsentService {
  Future<bool> answer = Future.value(true);
  int calls = 0;

  @override
  Future<bool> gather() {
    calls++;
    return answer;
  }
}

class _Storage implements AvatarTrialStorage {
  final reads = <String, Future<AvatarTrialSnapshot>>{};
  final saved = <String, AvatarTrialSnapshot>{};
  final loadOrder = <String>[];
  final writes = <(String, AvatarTrialSnapshot)>[];
  bool failWrites = false;

  @override
  Future<AvatarTrialSnapshot> load(String userId) async {
    loadOrder.add(userId);
    return reads[userId] ?? Future.value(saved[userId] ?? _empty);
  }

  @override
  Future<void> save(String userId, AvatarTrialSnapshot snapshot) async {
    writes.add((userId, snapshot));
    if (failWrites) throw StateError('write failed');
    saved[userId] = snapshot;
  }
}

class _ServerClock implements ServerClock {
  Future<DateTime> Function() answer = () async => throw StateError('offline');

  @override
  Future<DateTime> getServerTime() => answer();
}

class _RewardedGateway implements RewardedAdGateway {
  int loads = 0;
  String? lastUnit;
  var loaded = Completer<LoadedRewardedAd>();

  @override
  Future<LoadedRewardedAd> load(String adUnitId) {
    loads++;
    lastUnit = adUnitId;
    return loaded.future;
  }
}

class _Rewarded implements LoadedRewardedAd {
  int shows = 0;
  int disposals = 0;
  bool throwsOnShow = false;
  VoidCallback? earn;
  VoidCallback? close;
  VoidCallback? fail;

  @override
  Future<void> show({
    required VoidCallback onEarned,
    required VoidCallback onClosed,
    required VoidCallback onFailed,
  }) async {
    shows++;
    earn = onEarned;
    close = onClosed;
    fail = onFailed;
    if (throwsOnShow) throw StateError('show failed');
  }

  @override
  Future<void> dispose() async => disposals++;
}

class _InterstitialGateway implements InterstitialAdGateway {
  _InterstitialGateway(this.coordinator, this.ad);

  final MobileAdsCoordinator coordinator;
  final _Interstitial ad;
  int loads = 0;

  @override
  Future<void> initialize() => coordinator.start();

  @override
  Future<LoadedInterstitial> load(String adUnitId) async {
    loads++;
    if (loads > 1) return Completer<LoadedInterstitial>().future;
    return ad;
  }
}

class _Interstitial implements LoadedInterstitial {
  int shows = 0;
  VoidCallback? onClosed;

  @override
  Future<void> show({
    required VoidCallback onShown,
    required VoidCallback onClosed,
  }) async {
    shows++;
    this.onClosed = onClosed;
  }

  @override
  Future<void> dispose() async {}
}

class _Policy extends AdFrequencyPolicy {
  final counts = <int>[];

  @override
  bool shouldShow({
    required DateTime now,
    required DateTime? lastShownAt,
    required int gamesSinceLastAd,
  }) {
    counts.add(gamesSinceLastAd);
    return true;
  }
}
