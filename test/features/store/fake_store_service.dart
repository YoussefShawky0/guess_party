import 'dart:async';

import 'package:guess_party/core/services/resettable_store.dart';
import 'package:guess_party/core/services/store_service.dart';

StoreOffer offerOf(
  StoreProduct product,
  double raw, {
  String? price,
  String currency = 'EGP',
}) => StoreOffer(
  product: product,
  price: price ?? '$currency ${raw.toStringAsFixed(2)}',
  rawPrice: raw,
  currencyCode: currency,
);

/// The four offers of a build with ads: pass 99.99 against 29.99 + 49.99 +
/// 49.99, so the pass saves 23%.
Map<StoreProduct, StoreOffer> allOffers({String currency = 'EGP'}) => {
  StoreProduct.partyPass: offerOf(
    StoreProduct.partyPass,
    99.99,
    currency: currency,
  ),
  StoreProduct.removeAds: offerOf(
    StoreProduct.removeAds,
    29.99,
    currency: currency,
  ),
  StoreProduct.avatarPack01: offerOf(
    StoreProduct.avatarPack01,
    49.99,
    currency: currency,
  ),
  StoreProduct.avatarPack02: offerOf(
    StoreProduct.avatarPack02,
    49.99,
    currency: currency,
  ),
};

StoreSnapshot availableSnapshot({
  Map<StoreProduct, StoreOffer>? offers,
  Set<StoreProduct> owned = const {},
  Set<StoreProduct> pending = const {},
  StoreProduct? buying,
  OwnershipStatus ownership = OwnershipStatus.confirmed,
  bool isTestStore = false,
}) => StoreSnapshot(
  availability: StoreAvailability.available,
  ownership: ownership,
  offers: offers ?? allOffers(),
  owned: owned,
  pending: pending,
  buying: buying,
  isTestStore: isTestStore,
);

/// A store the test drives by hand. Streams are synchronous broadcasts.
class FakeStoreService implements StoreService, ResettableStore {
  FakeStoreService([StoreSnapshot initial = const StoreSnapshot()])
    : _current = initial;

  StoreSnapshot _current;
  final _changes = StreamController<StoreSnapshot>.broadcast(sync: true);
  final _outcomes = StreamController<StoreOutcome>.broadcast(sync: true);

  final bought = <StoreProduct>[];
  int restoreCalls = 0;
  int resets = 0;

  /// What [restore] answers, and the snapshot it publishes first (the real
  /// service changes `current` before `restore()` completes).
  bool restoreResult = true;
  StoreSnapshot? snapshotOnRestore;

  @override
  StoreSnapshot get current => _current;

  @override
  Stream<StoreSnapshot> get changes => _changes.stream;

  @override
  Stream<StoreOutcome> get outcomes => _outcomes.stream;

  void emit(StoreSnapshot snapshot) {
    _current = snapshot;
    _changes.add(snapshot);
  }

  void emitOutcome(StoreProduct product, StoreOutcomeKind kind) =>
      _outcomes.add(StoreOutcome(product, kind));

  @override
  Future<void> initialize() async {}

  @override
  Future<void> buy(StoreProduct product) async => bought.add(product);

  @override
  Future<bool> restore() async {
    restoreCalls++;
    final next = snapshotOnRestore;
    if (next != null) emit(next);
    return restoreResult;
  }

  @override
  Future<void> reset() async => resets++;

  @override
  Future<void> dispose() async {
    await _changes.close();
    await _outcomes.close();
  }
}
