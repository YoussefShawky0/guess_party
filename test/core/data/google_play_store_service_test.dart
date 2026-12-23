import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/google_play_store_gateway.dart';
import 'package:guess_party/core/data/google_play_store_service.dart';
import 'package:guess_party/core/data/store_storage.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:shared_preferences/shared_preferences.dart';

const removeAds = StoreProduct.removeAds;
const pack = StoreProduct.avatarPack01;
const animals = StoreProduct.avatarPack02;
const pass = StoreProduct.partyPass;
const storage = StoreStorage.play();

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  late _PlayGateway gateway;
  late GooglePlayStoreService store;
  late List<StoreOutcome> outcomes;
  late DateTime now;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    gateway = _PlayGateway();
    now = DateTime(2026);
    store = GooglePlayStoreService(
      adsEnabled: true,
      gateway: gateway,
      now: () => now,
      timeout: const Duration(milliseconds: 100),
    );
    outcomes = [];
    store.outcomes.listen(outcomes.add);
  });

  tearDown(() async {
    await store.dispose();
    await gateway.events.close();
  });

  test(
    'subscribes once before querying and loads the cache before Play answers',
    () async {
      await storage.save({removeAds});
      final query = Completer<QueryPurchaseDetailsResponse>();
      gateway.queryOverride = () => query.future;
      final first = store.initialize();
      expect(identical(first, store.initialize()), isTrue);
      await _flush();
      expect(gateway.calls, ['listen', 'ownership']);
      expect(store.current.ownership, OwnershipStatus.checking);
      expect(store.current.noAds, isTrue);
      query.complete(QueryPurchaseDetailsResponse(pastPurchases: []));
      await first;
      expect(gateway.calls, ['listen', 'ownership', 'offers']);
      expect(store.current.ownership, OwnershipStatus.confirmed);
    },
  );

  test(
    'query error preserves cached ownership and ignores a partial result',
    () async {
      await storage.save({removeAds});
      gateway.response = QueryPurchaseDetailsResponse(
        pastPurchases: [_purchase(pack.id)],
        error: _error(),
      );
      await store.initialize();
      expect(store.current.ownership, OwnershipStatus.cached);
      expect(store.current.owned, {removeAds});
      expect(await storage.read(), {removeAds});
      expect(gateway.acknowledged, isEmpty);
      expect(store.current.offers[pack]?.price, 'EGP 5.00');
      expect(store.current.offers.containsKey(pass), isFalse);
    },
  );

  test(
    'successful empty query clears ownership and cache after a failed query',
    () async {
      await storage.save({removeAds});
      gateway.response = QueryPurchaseDetailsResponse(
        pastPurchases: [],
        error: _error(),
      );
      await store.initialize();
      gateway.response = QueryPurchaseDetailsResponse(pastPurchases: []);
      expect(await store.restore(), isTrue);
      expect(store.current.ownership, OwnershipStatus.confirmed);
      expect(store.current.owned, isEmpty);
      expect(await storage.read(), isEmpty);
      expect(store.current.offers.containsKey(pass), isTrue);
    },
  );

  test(
    'pending grants nothing, blocks the pass, then purchased grants once',
    () async {
      await store.initialize();
      await store.buy(removeAds);
      expect(store.current.buying, removeAds);
      expect(store.current.owned, isEmpty);
      expect(outcomes, isEmpty);

      gateway.events.add([
        _purchase(removeAds.id, status: PurchaseStatus.pending),
      ]);
      await _flush();
      expect(store.current.buying, isNull);
      expect(store.current.owned, isEmpty);
      expect(store.current.pending, {removeAds});
      expect(store.current.offers.containsKey(pass), isFalse);
      expect(gateway.acknowledged, isEmpty);
      expect(outcomes, [
        const StoreOutcome(removeAds, StoreOutcomeKind.pending),
      ]);

      gateway.events.add([_purchase(removeAds.id)]);
      await _flush();
      expect(store.current.pending, isEmpty);
      expect(store.current.noAds, isTrue);
      expect(gateway.acknowledged, [removeAds.id]);
      expect(outcomes, [
        const StoreOutcome(removeAds, StoreOutcomeKind.pending),
      ]);
    },
  );

  test(
    'writes cache before acknowledgement, then retries on the next check',
    () async {
      await store.initialize();
      await store.buy(pack);
      final savedAtAcknowledgement = <Set<StoreProduct>>[];
      gateway.acknowledgeOverride = (purchase) async {
        savedAtAcknowledgement.add(await storage.read());
        if (gateway.acknowledged.length == 1) throw StateError('retry');
      };
      final purchase = _purchase(pack.id);
      gateway.events.add([purchase, purchase]);
      await _flush();
      expect(store.current.owned, {pack});
      expect(gateway.acknowledged, [pack.id]);
      expect(outcomes, [const StoreOutcome(pack, StoreOutcomeKind.purchased)]);
      gateway.response = QueryPurchaseDetailsResponse(
        pastPurchases: [purchase],
      );
      expect(await store.restore(), isTrue);
      expect(await store.restore(), isTrue);
      expect(gateway.acknowledged, [pack.id, pack.id]);
      expect(savedAtAcknowledgement, [
        {pack},
        {pack},
      ]);
      expect(outcomes, hasLength(1));
    },
  );

  test(
    'duplicates cannot regrant refunded purchases or repeat an outcome',
    () async {
      await store.initialize();
      await store.buy(pack);
      final purchase = _purchase(pack.id);
      gateway.events.add([purchase, purchase]);
      await _flush();
      expect(await store.restore(), isTrue);
      gateway.events.add([purchase]);
      await _flush();
      expect(store.current.owned, isEmpty);
      expect(gateway.acknowledged, [pack.id]);
      expect(outcomes, [const StoreOutcome(pack, StoreOutcomeKind.purchased)]);
    },
  );

  test(
    'checkout merges ownership of other products and ignores unknown IDs',
    () async {
      gateway.response = QueryPurchaseDetailsResponse(
        pastPurchases: [_purchase(pack.id, acknowledged: true)],
      );
      await store.initialize();
      await store.buy(animals);
      await store.buy(removeAds);
      expect(gateway.buys, [animals.id]);
      gateway.events.add([
        _purchase('unknown'),
        _purchase('another_unknown', status: PurchaseStatus.error),
        _purchase(animals.id),
      ]);
      await _flush();
      expect(store.current.owned, {pack, animals});
      expect(await storage.read(), {pack, animals});
      expect(gateway.acknowledged, [animals.id]);
      expect(outcomes, [
        const StoreOutcome(animals, StoreOutcomeKind.purchased),
      ]);
    },
  );

  for (final status in [PurchaseStatus.canceled, PurchaseStatus.error]) {
    test(
      'a productless Play ${status.name} ends the active checkout',
      () async {
        await store.initialize();
        await store.buy(pack);
        gateway.events.add([_purchase('', status: status)]);
        await _flush();
        expect(store.current.buying, isNull);
        expect(store.current.owned, isEmpty);
        expect(outcomes, [
          StoreOutcome(
            pack,
            status == PurchaseStatus.canceled
                ? StoreOutcomeKind.cancelled
                : StoreOutcomeKind.failed,
          ),
        ]);
        expect(gateway.acknowledged, isEmpty);
      },
    );
  }

  test(
    'restored purchases update ownership without checkout outcomes',
    () async {
      await store.initialize();
      gateway.events.add([_purchase(pack.id, status: PurchaseStatus.restored)]);
      await _flush();
      expect(store.current.owned, {pack});
      expect(gateway.acknowledged, [pack.id]);
      expect(outcomes, isEmpty);
    },
  );

  test(
    'a rejected launch fails checkout and restores an already-owned item',
    () async {
      await store.initialize();
      gateway.buyOverride = (_) async {
        gateway.response = QueryPurchaseDetailsResponse(
          pastPurchases: [_purchase(removeAds.id, acknowledged: true)],
        );
        return false;
      };
      await store.buy(removeAds);
      expect(store.current.buying, isNull);
      expect(store.current.noAds, isTrue);
      expect(outcomes, [
        const StoreOutcome(removeAds, StoreOutcomeKind.failed),
      ]);
    },
  );

  test('an explicit already-owned event reconciles ownership', () async {
    await store.initialize();
    await store.buy(pack);
    gateway.response = QueryPurchaseDetailsResponse(
      pastPurchases: [_purchase(pack.id, acknowledged: true)],
    );
    gateway.events.add([
      _purchase('', status: PurchaseStatus.error)
        ..error = _error(BillingResponse.itemAlreadyOwned.toString()),
    ]);
    await _flush();
    expect(store.current.buying, isNull);
    expect(store.current.owned, {pack});
    expect(gateway.queryCount, 2);
  });

  test('a throwing launch fails and leaves checkout available again', () async {
    await store.initialize();
    gateway.buyOverride = (_) async => throw StateError('launch failed');
    await store.buy(pack);
    expect(store.current.buying, isNull);
    expect(store.current.offers.containsKey(pack), isTrue);
    expect(outcomes, [const StoreOutcome(pack, StoreOutcomeKind.failed)]);
  });

  test(
    'refresh clears checkout after returning without a purchase event',
    () async {
      await store.initialize();
      await store.buy(removeAds);
      expect(store.current.buying, removeAds);
      expect(await store.restore(), isTrue);
      await _flush();
      expect(store.current.buying, isNull);
      expect(outcomes, [
        const StoreOutcome(removeAds, StoreOutcomeKind.failed),
      ]);
    },
  );

  test(
    'purchase delivered during refresh still ends the active checkout',
    () async {
      await store.initialize();
      await store.buy(pack);
      final pendingQuery = Completer<QueryPurchaseDetailsResponse>();
      gateway.queryOverride = () => pendingQuery.future;
      final restoring = store.restore();
      await _flush();
      final purchase = _purchase(pack.id);
      gateway.events.add([purchase]);
      pendingQuery.complete(
        QueryPurchaseDetailsResponse(pastPurchases: [purchase]),
      );
      expect(await restoring, isTrue);
      expect(outcomes, [const StoreOutcome(pack, StoreOutcomeKind.purchased)]);
      expect(gateway.acknowledged, [pack.id]);
    },
  );

  test('resume throttles checks unless checkout is open', () async {
    void resume() {
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    }

    await store.initialize();
    resume();
    await _flush();
    expect(gateway.queryCount, 1);
    now = now.add(const Duration(minutes: 1));
    resume();
    await _flush();
    expect(gateway.queryCount, 2);
    await store.buy(removeAds);
    resume();
    await _flush();
    expect(gateway.queryCount, 3);
    expect(store.current.buying, isNull);
  });

  test(
    'a build without ads still restores them but queries only avatar offers',
    () async {
      await store.dispose();
      store = GooglePlayStoreService(adsEnabled: false, gateway: gateway);
      gateway.response = QueryPurchaseDetailsResponse(
        pastPurchases: [_purchase(pass.id)],
      );
      await store.initialize();
      expect(gateway.productIds, {pack.id, animals.id});
      expect(store.current.owned, {pass});
      expect(store.current.offers, isEmpty);
    },
  );

  test(
    'hanging ownership, offers and checkout time out independently',
    () async {
      await storage.save({animals});
      gateway.queryOverride = () =>
          Completer<QueryPurchaseDetailsResponse>().future;
      gateway.productsOverride = () =>
          Completer<ProductDetailsResponse>().future;
      final initializing = store.initialize();
      expect(store.current.ownership, OwnershipStatus.checking);
      await initializing;
      expect(store.current.ownership, OwnershipStatus.cached);
      expect(store.current.owned, {animals});
      expect(store.current.availability, StoreAvailability.unavailable);
      gateway.productsOverride = null;
      expect(await store.restore(), isFalse);
      gateway.buyOverride = (_) => Completer<bool>().future;
      await store.buy(pack);
      expect(store.current.buying, isNull);
      expect(outcomes, [const StoreOutcome(pack, StoreOutcomeKind.failed)]);
    },
  );

  test(
    'dispose cancels its stream and resume listener and closes both outputs',
    () async {
      final changesDone = store.changes.drain<void>();
      final outcomesDone = store.outcomes.drain<void>();
      await store.initialize();
      await store.dispose();
      await Future.wait([changesDone, outcomesDone]);
      expect(gateway.events.hasListener, isFalse);
      now = now.add(const Duration(minutes: 1));
      binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      gateway.events.add([_purchase(pack.id)]);
      await _flush();
      expect(gateway.queryCount, 1);
      expect(gateway.acknowledged, isEmpty);
      expect(await store.restore(), isFalse);
    },
  );
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

IAPError _error([String message = 'offline']) =>
    IAPError(source: 'google_play', code: 'purchase_error', message: message);

GooglePlayPurchaseDetails _purchase(
  String id, {
  PurchaseStatus status = PurchaseStatus.purchased,
  bool acknowledged = false,
}) {
  final purchase = GooglePlayPurchaseDetails.fromPurchase(
    PurchaseWrapper(
      orderId: 'order-$id',
      packageName: 'test',
      purchaseTime: 0,
      purchaseToken: id,
      signature: '',
      products: [id],
      isAutoRenewing: false,
      originalJson: '',
      isAcknowledged: acknowledged,
      purchaseState: status == PurchaseStatus.pending
          ? PurchaseStateWrapper.pending
          : PurchaseStateWrapper.purchased,
    ),
  ).single;
  return purchase..status = status;
}

class _PlayGateway implements PlayStoreGateway {
  final calls = <String>[];
  late final events = StreamController<List<PurchaseDetails>>.broadcast(
    onListen: () => calls.add('listen'),
  );
  final buys = <String>[];
  final acknowledged = <String>[];
  Set<String> productIds = {};
  int get queryCount => calls.where((call) => call == 'ownership').length;
  QueryPurchaseDetailsResponse response = QueryPurchaseDetailsResponse(
    pastPurchases: [],
  );
  Future<QueryPurchaseDetailsResponse> Function()? queryOverride;
  Future<ProductDetailsResponse> Function()? productsOverride;
  Future<bool> Function(ProductDetails)? buyOverride;
  Future<void> Function(PurchaseDetails)? acknowledgeOverride;

  @override
  Stream<List<PurchaseDetails>> get purchases => events.stream;

  @override
  Future<QueryPurchaseDetailsResponse> queryPurchases() async {
    calls.add('ownership');
    return queryOverride == null ? response : await queryOverride!();
  }

  @override
  Future<ProductDetailsResponse> queryProducts(Set<String> ids) async {
    calls.add('offers');
    productIds = ids;
    return productsOverride == null
        ? ProductDetailsResponse(
            productDetails: [
              for (final id in ids)
                ProductDetails(
                  id: id,
                  title: id,
                  description: '',
                  price: 'EGP 5.00',
                  rawPrice: 5,
                  currencyCode: 'EGP',
                ),
            ],
            notFoundIDs: [],
          )
        : await productsOverride!();
  }

  @override
  Future<bool> buy(ProductDetails product) async {
    buys.add(product.id);
    return buyOverride == null ? true : await buyOverride!(product);
  }

  @override
  Future<void> acknowledge(PurchaseDetails purchase) async {
    acknowledged.add(purchase.productID);
    await acknowledgeOverride?.call(purchase);
  }
}
