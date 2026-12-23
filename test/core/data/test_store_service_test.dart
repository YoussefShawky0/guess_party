import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/store_storage.dart';
import 'package:guess_party/core/data/test_store_service.dart';
import 'package:guess_party/core/services/resettable_store.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

const removeAds = StoreProduct.removeAds;
const pack = StoreProduct.avatarPack01;
const pass = StoreProduct.partyPass;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('never confirms an empty set before the saved purchases are read, '
      'which would look like a refund', () async {
    await const StoreStorage.test().save({pack});
    final store = TestStoreService(adsEnabled: true);
    addTearDown(store.dispose);
    final seen = <StoreSnapshot>[store.current];
    store.changes.listen(seen.add);

    await store.initialize();
    await Future<void>.delayed(Duration.zero);

    expect(seen.first.ownership, OwnershipStatus.checking);
    expect(seen.last.owned, {pack});
    for (final snapshot in seen) {
      if (snapshot.ownership == OwnershipStatus.confirmed) {
        expect(snapshot.owned, {pack});
      }
    }
  });

  test(
    'test prices, delayed purchase, persistence, restore and reset',
    () async {
      const playStorage = StoreStorage.play();
      const testStorage = StoreStorage.test();
      await playStorage.save({removeAds});
      final store = TestStoreService(
        adsEnabled: true,
        checkoutDelay: const Duration(milliseconds: 1),
      );
      addTearDown(store.dispose);
      final outcomes = <StoreOutcome>[];
      store.outcomes.listen(outcomes.add);
      await store.initialize();
      expect(store.current.isTestStore, isTrue);
      expect(store.current.ownership, OwnershipStatus.confirmed);
      expect(store.current.offers.length, 4);
      expect(store.current.offers.values.map((offer) => offer.price).toSet(), {
        'Test',
      });
      expect(store.current.owned, isEmpty);

      final buying = store.buy(pack);
      expect(store.current.buying, pack);
      expect(store.current.owned, isEmpty);
      await buying;
      await Future<void>.delayed(Duration.zero);
      expect(store.current.owned, {pack});
      expect(store.current.offers.containsKey(pass), isFalse);
      expect(outcomes, [const StoreOutcome(pack, StoreOutcomeKind.purchased)]);
      expect(await testStorage.read(), {pack});

      await testStorage.save({pass});
      expect(await store.restore(), isTrue);
      expect(store.current.owned, {pass});
      expect(store.current.noAds, isTrue);
      expect(store.current.offers, isEmpty);

      final ResettableStore resettable = store;
      await resettable.reset();
      expect(store.current.owned, isEmpty);
      expect(store.current.offers.length, 4);
      expect(await testStorage.read(), isEmpty);
      expect(await playStorage.read(), {removeAds});
    },
  );

  test(
    'ads-off test store only sells packs and reset invalidates delayed buy',
    () async {
      final store = TestStoreService(adsEnabled: false);
      addTearDown(store.dispose);
      await store.initialize();
      expect(store.current.offers.keys.toSet(), {
        pack,
        StoreProduct.avatarPack02,
      });
      await store.buy(removeAds);
      expect(store.current.buying, isNull);
      final buying = store.buy(pack);
      expect(store.current.buying, pack);
      await store.reset();
      await buying;
      expect(store.current.owned, isEmpty);
      expect(await const StoreStorage.test().read(), isEmpty);
    },
  );
}
