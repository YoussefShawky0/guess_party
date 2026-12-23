import 'dart:async';

import 'package:guess_party/core/data/store_selection.dart';
import 'package:guess_party/core/data/store_state_controller.dart';
import 'package:guess_party/core/data/store_storage.dart';
import 'package:guess_party/core/services/resettable_store.dart';
import 'package:guess_party/core/services/store_service.dart';

class TestStoreService implements StoreService, ResettableStore {
  TestStoreService({
    required bool adsEnabled,
    Duration checkoutDelay = const Duration(milliseconds: 300),
    Duration timeout = const Duration(seconds: 5),
  }) : _checkoutDelay = checkoutDelay,
       _timeout = timeout,
       _catalog = {
         for (final product in StoreProduct.values)
           if (isStoreProductEnabled(product, adsEnabled: adsEnabled))
             product: StoreOffer(
               product: product,
               price: 'Test',
               rawPrice: 0,
               currencyCode: '',
             ),
       };

  final Duration _checkoutDelay;
  final Duration _timeout;
  final Map<StoreProduct, StoreOffer> _catalog;
  final _storage = const StoreStorage.test();
  final _state = StoreStateController(
    // Stays `checking` until the saved purchases are read: "confirmed" with
    // nothing owned would look like a refund.
    current: const StoreSnapshot(isTestStore: true),
  );

  Future<void> _queue = Future.value();
  Future<void>? _initialization;
  Object? _checkout;
  bool _disposed = false;

  @override
  StoreSnapshot get current => _state.current;

  @override
  Stream<StoreSnapshot> get changes => _state.changes;

  @override
  Stream<StoreOutcome> get outcomes => _state.outcomes;

  void _update(StoreSnapshot snapshot) {
    if (!_disposed) _state.update(snapshot, _catalog);
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final next = _queue.then((_) => operation());
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  @override
  Future<void> initialize() => _initialization ??= restore().then((_) {});

  @override
  Future<bool> restore() => _enqueue(() async {
    if (_disposed) return false;
    try {
      final owned = await _storage.read(reload: true).timeout(_timeout);
      _update(
        current.copyWith(
          availability: StoreAvailability.available,
          ownership: OwnershipStatus.confirmed,
          owned: Set.unmodifiable(owned),
        ),
      );
      return !_disposed;
    } catch (_) {
      _update(
        current.copyWith(
          availability: StoreAvailability.unavailable,
          ownership: OwnershipStatus.cached,
        ),
      );
      return false;
    }
  });

  @override
  Future<void> buy(StoreProduct product) async {
    if (_disposed ||
        _checkout != null ||
        current.availability != StoreAvailability.available ||
        !current.offers.containsKey(product)) {
      return;
    }
    final checkout = Object();
    _checkout = checkout;
    _update(current.copyWith(buying: () => product));
    await Future<void>.delayed(_checkoutDelay);
    await _enqueue(() async {
      if (_disposed || _checkout != checkout) return;
      final owned = Set<StoreProduct>.unmodifiable({...current.owned, product});
      var result = StoreOutcomeKind.purchased;
      try {
        await _storage.save(owned).timeout(_timeout);
        if (_checkout == checkout) _update(current.copyWith(owned: owned));
      } catch (_) {
        result = StoreOutcomeKind.failed;
      }
      if (_disposed || _checkout != checkout) return;
      _checkout = null;
      _update(current.copyWith(buying: () => null));
      _state.outcome(product, result);
    });
  }

  @override
  Future<void> reset() async {
    if (_disposed) return;
    _checkout = null;
    _update(current.copyWith(buying: () => null));
    await _enqueue(() async {
      if (_disposed) return;
      await _storage.save(const {}).timeout(_timeout);
      _update(current.copyWith(owned: const {}, pending: const {}));
    });
  }

  @override
  Future<void> dispose() async {
    _disposed = true;
    await _state.close();
  }
}
