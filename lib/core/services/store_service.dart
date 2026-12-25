import 'package:equatable/equatable.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

/// Everything on sale. All are one-time, non-consumable and cosmetic or
/// convenience only: nothing here may ever change the game itself.
enum StoreProduct {
  removeAds('remove_ads'),
  avatarPack01('avatar_pack_01'),
  avatarPack02('avatar_pack_02'),
  partyPass('party_pass');

  const StoreProduct(this.id);

  /// The Play Console product id. Never change or reuse one.
  final String id;

  static StoreProduct? fromId(String id) {
    for (final product in values) {
      if (product.id == id) return product;
    }
    return null;
  }
}

/// A product that can be bought now, with the price text from the store.
class StoreOffer extends Equatable {
  const StoreOffer({
    required this.product,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
  });

  final StoreProduct product;

  /// Localized by the store. Show it as it is, never build one by hand.
  final String price;
  final double rawPrice;
  final String currencyCode;

  @override
  List<Object?> get props => [product, price, rawPrice, currencyCode];
}

enum StoreAvailability { loading, available, unavailable }

/// How sure we are about [StoreSnapshot.owned].
enum OwnershipStatus {
  /// The first check of this session has not finished yet.
  checking,

  /// The store answered this session: [StoreSnapshot.owned] is the truth.
  confirmed,

  /// The store could not answer: [StoreSnapshot.owned] is what we knew before.
  cached,
}

class StoreSnapshot extends Equatable {
  const StoreSnapshot({
    this.availability = StoreAvailability.loading,
    this.ownership = OwnershipStatus.checking,
    this.offers = const {},
    this.owned = const {},
    this.pending = const {},
    this.buying,
    this.isTestStore = false,
  });

  final StoreAvailability availability;
  final OwnershipStatus ownership;

  /// Only products that may be sold now. Ad removal is missing here while
  /// the build shows no ads.
  final Map<StoreProduct, StoreOffer> offers;

  /// Exactly what was bought (the Party Pass is not expanded).
  final Set<StoreProduct> owned;

  /// Paid for but not cleared yet (cash or slow card). Grants nothing.
  final Set<StoreProduct> pending;

  /// The checkout that is open now.
  final StoreProduct? buying;

  /// No money moves: development and staging builds.
  final bool isTestStore;

  /// Whether to show a way into the store: it works, or something is owned.
  bool get isStoreVisible =>
      availability != StoreAvailability.unavailable || owned.isNotEmpty;

  /// Owned directly or through the Party Pass.
  bool has(StoreProduct product) =>
      owned.contains(product) || owned.contains(StoreProduct.partyPass);

  bool get noAds => has(StoreProduct.removeAds);

  /// Whether the player may pick [avatarId]. Every avatar can always be
  /// *shown*, whoever owns it.
  bool canUseAvatar(String avatarId) {
    if (AvatarCatalog.isFree(avatarId)) return true;
    final product = productForAvatar(avatarId);
    return product != null && has(product);
  }

  static StoreProduct? productForAvatar(String avatarId) {
    if (AvatarCatalog.disguiseIds.contains(avatarId)) {
      return StoreProduct.avatarPack01;
    }
    if (AvatarCatalog.animalIds.contains(avatarId)) {
      return StoreProduct.avatarPack02;
    }
    return null;
  }

  StoreSnapshot copyWith({
    StoreAvailability? availability,
    OwnershipStatus? ownership,
    Map<StoreProduct, StoreOffer>? offers,
    Set<StoreProduct>? owned,
    Set<StoreProduct>? pending,
    StoreProduct? Function()? buying,
    bool? isTestStore,
  }) => StoreSnapshot(
    availability: availability ?? this.availability,
    ownership: ownership ?? this.ownership,
    offers: offers ?? this.offers,
    owned: owned ?? this.owned,
    pending: pending ?? this.pending,
    buying: buying == null ? this.buying : buying(),
    isTestStore: isTestStore ?? this.isTestStore,
  );

  @override
  List<Object?> get props => [
    availability,
    ownership,
    offers,
    owned,
    pending,
    buying,
    isTestStore,
  ];
}

enum StoreOutcomeKind { purchased, pending, cancelled, failed }

/// The end of one checkout started in this session. Restored purchases never
/// produce one.
class StoreOutcome extends Equatable {
  const StoreOutcome(this.product, this.kind);

  final StoreProduct product;
  final StoreOutcomeKind kind;

  @override
  List<Object?> get props => [product, kind];
}

/// Buying and owning. One instance lives as long as the app.
abstract interface class StoreService {
  StoreSnapshot get current;

  /// Broadcast. Emits after every change of [current].
  Stream<StoreSnapshot> get changes;

  /// Broadcast.
  Stream<StoreOutcome> get outcomes;

  /// Loads the cache, then offers and ownership. Never throws and never
  /// needs to be awaited: the app starts without it.
  Future<void> initialize();

  /// Opens the checkout. The result arrives on [outcomes]. Does nothing when
  /// the product is not on offer, owned, pending, or a checkout is open.
  Future<void> buy(StoreProduct product);

  /// Asks the store again what this Play account owns. False when the store
  /// did not answer. Never throws.
  Future<bool> restore();

  Future<void> dispose();
}

/// For platforms without a store. The UI hides every entry point to it.
class DisabledStoreService implements StoreService {
  const DisabledStoreService();

  @override
  StoreSnapshot get current => const StoreSnapshot(
    availability: StoreAvailability.unavailable,
    ownership: OwnershipStatus.cached,
  );

  @override
  Stream<StoreSnapshot> get changes => const Stream.empty();

  @override
  Stream<StoreOutcome> get outcomes => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> buy(StoreProduct product) async {}

  @override
  Future<bool> restore() async => false;

  @override
  Future<void> dispose() async {}
}
