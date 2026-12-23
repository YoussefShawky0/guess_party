import 'dart:async';

import 'package:guess_party/core/services/store_service.dart';

class StoreStateController {
  StoreStateController({required this.current});

  StoreSnapshot current;
  final _changes = StreamController<StoreSnapshot>.broadcast();
  final _outcomes = StreamController<StoreOutcome>.broadcast();

  Stream<StoreSnapshot> get changes => _changes.stream;
  Stream<StoreOutcome> get outcomes => _outcomes.stream;
  bool get isClosed => _changes.isClosed;

  void update(StoreSnapshot next, Map<StoreProduct, StoreOffer> catalog) {
    if (isClosed) return;
    final offers = Map<StoreProduct, StoreOffer>.unmodifiable({
      for (final entry in catalog.entries)
        if (!next.has(entry.key) &&
            !next.pending.contains(entry.key) &&
            (entry.key != StoreProduct.partyPass ||
                (next.owned.isEmpty && next.pending.isEmpty)))
          entry.key: entry.value,
    });
    next = next.copyWith(offers: offers);
    if (next == current) return;
    current = next;
    _changes.add(next);
  }

  void outcome(StoreProduct product, StoreOutcomeKind kind) {
    if (!isClosed) _outcomes.add(StoreOutcome(product, kind));
  }

  Future<void> close() async {
    await Future.wait([_changes.close(), _outcomes.close()]);
  }
}
