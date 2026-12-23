import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:guess_party/core/data/google_play_store_gateway.dart';
import 'package:guess_party/core/data/store_selection.dart';
import 'package:guess_party/core/data/store_state_controller.dart';
import 'package:guess_party/core/data/store_storage.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';

class GooglePlayStoreService implements StoreService {
  GooglePlayStoreService({
    required bool adsEnabled,
    PlayStoreGateway? gateway,
    Duration timeout = const Duration(seconds: 5),
    DateTime Function() now = DateTime.now,
  }) : _gateway = gateway ?? GooglePlayStoreGateway(),
       _timeout = timeout,
       _now = now,
       _ids = {
         for (final product in StoreProduct.values)
           if (isStoreProductEnabled(product, adsEnabled: adsEnabled))
             product.id,
       };

  final PlayStoreGateway _gateway;
  final Duration _timeout;
  final DateTime Function() _now;
  final Set<String> _ids;
  final _storage = const StoreStorage.play();
  final _state = StoreStateController(current: const StoreSnapshot());
  final _products = <StoreProduct, ProductDetails>{};
  final _catalog = <StoreProduct, StoreOffer>{};
  final _seen = <(String, StoreProduct), PurchaseStatus>{};
  final _acknowledged = <String>{};
  final _toAcknowledge = <String, PurchaseDetails>{};

  Future<void> _queue = Future.value();
  Future<void>? _initialization;
  Future<bool>? _refreshing;
  StreamSubscription<List<PurchaseDetails>>? _subscription;
  AppLifecycleListener? _lifecycle;
  DateTime? _lastCheck;
  _Checkout? _checkout;
  Set<StoreProduct>? _saved;
  bool _disposed = false;

  @override
  StoreSnapshot get current => _state.current;

  @override
  Stream<StoreSnapshot> get changes => _state.changes;

  @override
  Stream<StoreOutcome> get outcomes => _state.outcomes;

  void _update(StoreSnapshot next) {
    if (!_disposed) _state.update(next, _catalog);
  }

  Future<T> _enqueue<T>(Future<T> Function() operation) {
    final next = _queue.then((_) => operation());
    _queue = next.then<void>((_) {}, onError: (Object _, StackTrace _) {});
    return next;
  }

  @override
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (_disposed) return;
    try {
      _subscription = _gateway.purchases.listen((purchases) {
        final checkout = _checkout;
        unawaited(_enqueue(() => _handlePurchases(purchases, checkout)));
      }, onError: (Object _) {});
      _lifecycle = AppLifecycleListener(onResume: _onResume);
    } catch (_) {
      _update(
        current.copyWith(
          availability: StoreAvailability.unavailable,
          ownership: OwnershipStatus.cached,
        ),
      );
      return;
    }

    await _enqueue(() async {
      try {
        final owned = await _storage.read().timeout(_timeout);
        _saved = owned;
        _update(current.copyWith(owned: Set.unmodifiable(owned)));
      } catch (_) {
        // Play can still provide the authoritative answer.
      }
    });
    if (_disposed) return;
    await _refresh();
  }

  void _onResume() {
    final checkout = _checkout;
    if (checkout != null && !checkout.launched) {
      checkout.resumedDuringLaunch = true;
      return;
    }
    final lastCheck = _lastCheck;
    if (checkout == null &&
        lastCheck != null &&
        _now().difference(lastCheck) < const Duration(minutes: 1)) {
      return;
    }
    unawaited(restore());
  }

  @override
  Future<bool> restore() async {
    if (_disposed) return false;
    if (_initialization == null) {
      await initialize();
      return !_disposed && current.ownership == OwnershipStatus.confirmed;
    }
    return _refresh();
  }

  Future<bool> _refresh() => _refreshing ??= _refreshStore().whenComplete(() {
    _refreshing = null;
  });

  Future<bool> _refreshStore() async {
    final checkout = _checkout;
    final ok = await _enqueue(_queryOwnership);
    // Process purchase events delivered during the query before closing a
    // checkout for which Play sent no event.
    await _enqueue(() async {
      if (checkout == null || !checkout.launched || _checkout != checkout) {
        return;
      }
      final product = checkout.product;
      _finishCheckout(
        checkout,
        current.has(product)
            ? null
            : current.pending.contains(product)
            ? StoreOutcomeKind.pending
            : StoreOutcomeKind.failed,
      );
    });
    if (!_disposed && current.availability != StoreAvailability.available) {
      await _queryOffers();
    }
    return ok;
  }

  Future<bool> _queryOwnership() async {
    if (_disposed) return false;
    _lastCheck = _now();
    try {
      final response = await _gateway.queryPurchases().timeout(_timeout);
      if (response.error != null) throw response.error!;
      if (_disposed) return false;

      final owned = <StoreProduct>{};
      final pending = <StoreProduct>{};
      _toAcknowledge.clear();
      for (final purchase in response.pastPurchases) {
        final product = StoreProduct.fromId(purchase.productID);
        if (product == null) continue;
        final token = purchase.verificationData.serverVerificationData;
        switch (purchase.status) {
          case PurchaseStatus.purchased:
          case PurchaseStatus.restored:
            owned.add(product);
            if (_checkout?.product != product) {
              _seen[(token, product)] = purchase.status;
            }
            _trackAcknowledgement(purchase);
          case PurchaseStatus.pending:
            pending.add(product);
            if (_checkout?.product != product) {
              _seen[(token, product)] = purchase.status;
            }
          case PurchaseStatus.error:
          case PurchaseStatus.canceled:
            break;
        }
      }
      _update(
        current.copyWith(
          ownership: OwnershipStatus.confirmed,
          owned: Set.unmodifiable(owned),
          pending: Set.unmodifiable(pending.difference(owned)),
        ),
      );
    } catch (_) {
      _update(current.copyWith(ownership: OwnershipStatus.cached));
      await _saveAndAcknowledge();
      return false;
    }
    await _saveAndAcknowledge();
    return !_disposed;
  }

  Future<void> _queryOffers() async {
    try {
      final response = await _gateway.queryProducts(_ids).timeout(_timeout);
      if (_disposed) return;
      if (response.error != null) throw response.error!;
      for (final details in response.productDetails) {
        if (!_ids.contains(details.id)) continue;
        final product = StoreProduct.fromId(details.id)!;
        _products[product] = details;
        _catalog[product] = StoreOffer(
          product: product,
          price: details.price,
          rawPrice: details.rawPrice,
          currencyCode: details.currencyCode,
        );
      }
    } catch (_) {
      // The user may retry through restore.
    }
    _update(
      current.copyWith(
        availability: _products.isEmpty
            ? StoreAvailability.unavailable
            : StoreAvailability.available,
      ),
    );
  }

  @override
  Future<void> buy(StoreProduct product) async {
    final details = _products[product];
    if (_disposed ||
        _checkout != null ||
        details == null ||
        !current.offers.containsKey(product)) {
      return;
    }

    final checkout = _Checkout(product);
    _checkout = checkout;
    _update(current.copyWith(buying: () => product));
    try {
      if (await _gateway.buy(details).timeout(_timeout)) {
        if (_checkout != checkout) return;
        checkout.launched = true;
        if (checkout.resumedDuringLaunch) await restore();
        return;
      }
    } catch (_) {
      // Failed launch, including a timeout.
    }
    if (_checkout != checkout) return;
    _finishCheckout(checkout, StoreOutcomeKind.failed);
    // buyNonConsumable collapses ITEM_ALREADY_OWNED into false on Android.
    await restore();
  }

  Future<void> _handlePurchases(
    List<PurchaseDetails> purchases,
    _Checkout? checkout,
  ) async {
    if (_disposed) return;
    var granted = false;
    for (final purchase in purchases) {
      final product = StoreProduct.fromId(purchase.productID);
      final matchesCheckout =
          checkout != null &&
          _checkout == checkout &&
          (product == checkout.product || purchase.productID.isEmpty);
      final status = purchase.status;
      if (status == PurchaseStatus.error || status == PurchaseStatus.canceled) {
        if (matchesCheckout) {
          _finishCheckout(
            checkout,
            status == PurchaseStatus.canceled
                ? StoreOutcomeKind.cancelled
                : StoreOutcomeKind.failed,
          );
          if (purchase.error?.message ==
              BillingResponse.itemAlreadyOwned.toString()) {
            unawaited(restore());
          }
        }
        continue;
      }

      final token = purchase.verificationData.serverVerificationData;
      if (product == null || token.isEmpty) continue;
      final key = (token, product);
      final previous = _seen[key];
      if (previous == PurchaseStatus.purchased ||
          previous == PurchaseStatus.restored ||
          (previous == status && !matchesCheckout)) {
        continue;
      }
      _seen[key] = status;
      if (status == PurchaseStatus.pending) {
        if (!current.has(product)) {
          _update(
            current.copyWith(
              pending: Set.unmodifiable({...current.pending, product}),
            ),
          );
        }
        if (matchesCheckout) {
          _finishCheckout(checkout, StoreOutcomeKind.pending);
        }
        continue;
      }

      granted = true;
      _update(
        current.copyWith(
          owned: Set.unmodifiable({...current.owned, product}),
          pending: Set.unmodifiable(current.pending.difference({product})),
        ),
      );
      _trackAcknowledgement(purchase);
      if (matchesCheckout) {
        _finishCheckout(
          checkout,
          status == PurchaseStatus.purchased
              ? StoreOutcomeKind.purchased
              : null,
        );
      }
    }
    if (granted) await _saveAndAcknowledge();
  }

  void _finishCheckout(_Checkout checkout, StoreOutcomeKind? kind) {
    if (_disposed || _checkout != checkout) return;
    _checkout = null;
    _update(current.copyWith(buying: () => null));
    if (kind != null) _state.outcome(checkout.product, kind);
  }

  void _trackAcknowledgement(PurchaseDetails purchase) {
    final token = purchase.verificationData.serverVerificationData;
    if (token.isNotEmpty &&
        purchase.pendingCompletePurchase &&
        !_acknowledged.contains(token)) {
      _toAcknowledge[token] = purchase;
    }
  }

  Future<void> _saveAndAcknowledge() async {
    if (_disposed) return;
    final owned = current.owned;
    try {
      final saved = _saved;
      if (saved == null ||
          saved.length != owned.length ||
          !saved.containsAll(owned)) {
        await _storage.save(owned).timeout(_timeout);
        _saved = owned;
      }
    } catch (_) {
      // Acknowledge only after ownership has been saved.
      return;
    }
    if (_disposed) return;

    await Future.wait([
      for (final entry in _toAcknowledge.entries.toList())
        _acknowledge(entry.key, entry.value),
    ]);
  }

  Future<void> _acknowledge(String token, PurchaseDetails purchase) async {
    try {
      await _gateway.acknowledge(purchase).timeout(_timeout);
      _acknowledged.add(token);
      _toAcknowledge.remove(token);
    } catch (_) {
      // Keep it queued for the next ownership check.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _lifecycle?.dispose();
    await _subscription?.cancel();
    await _state.close();
  }
}

class _Checkout {
  _Checkout(this.product);

  final StoreProduct product;
  bool launched = false;
  bool resumedDuringLaunch = false;
}
