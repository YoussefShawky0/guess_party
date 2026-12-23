import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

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
  /// With a [trialService], a purchase of a pack one of whose avatars this
  /// account has tried is reported (product id only).
  StoreCubit({
    required StoreService service,
    required AnalyticsService analytics,
    AvatarTrialService? trialService,
  }) : _service = service,
       _analytics = analytics,
       _trialService = trialService,
       super(StoreState(snapshot: service.current)) {
    _changes = service.changes.listen(
      (snapshot) => emit(state.copyWith(snapshot: snapshot)),
    );
    _outcomes = service.outcomes.listen((outcome) {
      _analytics.track(StoreCheckoutEndedEvent(outcome: outcome));
      if (outcome.kind == StoreOutcomeKind.purchased) {
        _trackBoughtAfterTrial(outcome.product);
      }
      emit(state.copyWith(outcome: outcome, outcomeSeq: state.outcomeSeq + 1));
    });
  }

  final StoreService _service;
  final AnalyticsService _analytics;
  final AvatarTrialService? _trialService;

  void _trackBoughtAfterTrial(StoreProduct product) {
    final tried = _trialService?.current.tried;
    if (tried == null || tried.isEmpty) return;
    final avatars = switch (product) {
      StoreProduct.avatarPack01 => AvatarCatalog.disguiseIds,
      StoreProduct.avatarPack02 => AvatarCatalog.animalIds,
      StoreProduct.partyPass => [
        ...AvatarCatalog.disguiseIds,
        ...AvatarCatalog.animalIds,
      ],
      StoreProduct.removeAds => const <String>[],
    };
    if (avatars.any(tried.contains)) {
      _analytics.track(
        AvatarSheetEvent(
          step: AvatarSheetStep.packBoughtAfterTrial,
          product: product,
        ),
      );
    }
  }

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
