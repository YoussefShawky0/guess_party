import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';

class StoreState extends Equatable {
  const StoreState({
    required this.snapshot,
    this.outcome,
    this.outcomeSeq = 0,
    this.restoring = false,
    this.restored,
    this.restoreSeq = 0,
  });

  final StoreSnapshot snapshot;

  /// The latest finished checkout. [outcomeSeq] grows each time, so the same
  /// outcome twice is still announced twice.
  final StoreOutcome? outcome;
  final int outcomeSeq;

  final bool restoring;

  /// The latest answer of "Restore purchases"; see [restoreSeq].
  final bool? restored;
  final int restoreSeq;

  StoreState copyWith({
    StoreSnapshot? snapshot,
    StoreOutcome? outcome,
    int? outcomeSeq,
    bool? restoring,
    bool? restored,
    int? restoreSeq,
  }) => StoreState(
    snapshot: snapshot ?? this.snapshot,
    outcome: outcome ?? this.outcome,
    outcomeSeq: outcomeSeq ?? this.outcomeSeq,
    restoring: restoring ?? this.restoring,
    restored: restored ?? this.restored,
    restoreSeq: restoreSeq ?? this.restoreSeq,
  );

  @override
  List<Object?> get props => [
    snapshot,
    outcome,
    outcomeSeq,
    restoring,
    restored,
    restoreSeq,
  ];
}

/// Screens talk to the store through this. The purchases themselves live in
/// [StoreService], so closing a screen never loses one.
class StoreCubit extends Cubit<StoreState> {
  StoreCubit({
    required StoreService service,
    required AnalyticsService analytics,
  }) : _service = service,
       _analytics = analytics,
       super(StoreState(snapshot: service.current)) {
    _changes = service.changes.listen(
      (snapshot) => emit(state.copyWith(snapshot: snapshot)),
    );
    _outcomes = service.outcomes.listen((outcome) {
      _analytics.track(StoreCheckoutEndedEvent(outcome: outcome));
      emit(state.copyWith(outcome: outcome, outcomeSeq: state.outcomeSeq + 1));
    });
  }

  final StoreService _service;
  final AnalyticsService _analytics;
  late final StreamSubscription<StoreSnapshot> _changes;
  late final StreamSubscription<StoreOutcome> _outcomes;

  void trackOpened(StoreSource source) =>
      _analytics.track(StoreOpenedEvent(source: source));

  Future<void> buy(StoreProduct product) async {
    final snapshot = _service.current;
    if (snapshot.buying != null ||
        snapshot.has(product) ||
        snapshot.pending.contains(product) ||
        !snapshot.offers.containsKey(product)) {
      return;
    }
    _analytics.track(StoreCheckoutStartedEvent(product: product));
    await _service.buy(product);
  }

  Future<void> restore() async {
    if (state.restoring) return;
    emit(state.copyWith(restoring: true));
    final ok = await _service.restore();
    if (isClosed) return;
    emit(
      state.copyWith(
        restoring: false,
        restored: ok,
        restoreSeq: state.restoreSeq + 1,
      ),
    );
  }

  @override
  Future<void> close() async {
    await _changes.cancel();
    await _outcomes.cancel();
    return super.close();
  }
}
