import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/utils/cairo_time.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/repositories/season_repository.dart';
import 'package:guess_party/features/season/domain/season_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Something the player earned that deserves one proper moment: a road prize
/// or the legendary. Plain daily coins are not one.
class SeasonCelebration extends Equatable {
  const SeasonCelebration.milestone(String this.seasonId, int this.step)
    : itemId = null;

  const SeasonCelebration.legendary(String this.seasonId, String this.itemId)
    : step = null;

  final String? seasonId;
  final int? step;
  final String? itemId;

  bool get isLegendary => itemId != null;

  @override
  List<Object?> get props => [seasonId, step, itemId];
}

class SeasonState extends Equatable {
  const SeasonState({
    this.snapshot,
    this.isLoading = false,
    this.isSaving = false,
    this.celebrations = const [],
    this.unseenCoins = 0,
    this.unseenSteps = 0,
  });

  final SeasonSnapshot? snapshot;
  final bool isLoading;
  final bool isSaving;
  final List<SeasonCelebration> celebrations;

  /// Daily coins and steps the road page has not told the player about yet.
  final int unseenCoins;
  final int unseenSteps;

  /// False until an answer was read: the server may not know seasons at all,
  /// and then every entry stays hidden.
  bool get isAvailable => snapshot != null;

  SeasonState copyWith({
    SeasonSnapshot? snapshot,
    bool? isLoading,
    bool? isSaving,
    List<SeasonCelebration>? celebrations,
    int? unseenCoins,
    int? unseenSteps,
  }) => SeasonState(
    snapshot: snapshot ?? this.snapshot,
    isLoading: isLoading ?? this.isLoading,
    isSaving: isSaving ?? this.isSaving,
    celebrations: celebrations ?? this.celebrations,
    unseenCoins: unseenCoins ?? this.unseenCoins,
    unseenSteps: unseenSteps ?? this.unseenSteps,
  );

  @override
  List<Object?> get props => [
    snapshot,
    isLoading,
    isSaving,
    celebrations,
    unseenCoins,
    unseenSteps,
  ];
}

class SeasonCubit extends Cubit<SeasonState> {
  SeasonCubit({
    required SeasonRepository repository,
    required CurrentUserSource users,
    DateTime Function() now = DateTime.now,
  }) : _repository = repository,
       _users = users,
       _now = now,
       super(const SeasonState()) {
    _accounts = users.userIdChanges.listen(_changeAccount);
    _changeAccount(users.currentUserId);
  }

  final SeasonRepository _repository;
  final CurrentUserSource _users;
  final DateTime Function() _now;
  late final StreamSubscription<String?> _accounts;
  String? _userId;
  int _accountVersion = 0;
  Future<void> _queue = Future.value();
  final _seen = <String>{};
  bool _missing = false;

  /// When the phone read [SeasonState.snapshot]. Only the time that passed
  /// since then is taken from the phone, never its date.
  DateTime _syncedAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _changeAccount(String? userId) {
    if (isClosed || userId == _userId) return;
    _userId = userId;
    _accountVersion++;
    _queue = Future.value();
    _seen.clear();
    _missing = false;
    emit(SeasonState(isLoading: userId != null));
    if (userId != null) unawaited(sync());
  }

  /// The season of [userId], or null when it is not the signed-in account's.
  SeasonSnapshot? snapshotFor(String userId) =>
      userId == _userId && _isCurrent(userId, _accountVersion)
      ? state.snapshot
      : null;

  /// Whether the signed-in account owns the season avatar [id]. False while
  /// nothing is loaded: that is never a reason to take an avatar away.
  bool ownsAvatar(String id) => state.snapshot?.ownsAvatar(id) ?? false;

  /// The season avatars the signed-in account owns. Empty while nothing is
  /// loaded.
  List<String> get ownedAvatarIds => state.snapshot?.ownedAvatarIds ?? const [];

  Future<SeasonRefusal?> sync() => _submit(_repository.sync);

  Future<SeasonRefusal?> buy(SeasonItem item) {
    final price = item.price;
    if (price == null) return Future.value(SeasonRefusal.itemNotFound);
    return _submit(() => _repository.buyItem(item.id, price), saving: true);
  }

  Future<SeasonRefusal?> chooseRoad(String seasonId) =>
      _submit(() => _repository.setRoad(seasonId), saving: true);

  /// Turns the gold name or the victory dance on or off. A null id keeps the
  /// setting, 'none' clears it.
  Future<SeasonRefusal?> setExtras({String? nameColor, String? victoryId}) =>
      _submit(
        () => _repository.setExtras(nameColor: nameColor, victoryId: victoryId),
        saving: true,
      );

  /// A friend's album. Reads only: nothing of the account changes.
  Future<Either<SeasonFailure, SeasonAlbum>> friendAlbum(String userId) async {
    final result = await _repository.friendAlbum(userId);
    return result.leftMap(
      (failure) => failure is SeasonFailure
          ? failure
          : const SeasonFailure(SeasonRefusal.unavailable),
    );
  }

  /// The app came back to the foreground: a new Cairo day is a reason to ask
  /// again, and so is an earlier answer that never came.
  void onResume() {
    final snapshot = state.snapshot;
    if (snapshot == null) {
      if (!_missing && !state.isLoading) unawaited(sync());
      return;
    }
    final elapsed = _now().difference(_syncedAt);
    final estimate = snapshot.serverNow.add(
      elapsed.isNegative ? Duration.zero : elapsed,
    );
    if (CairoTime.day(estimate) != CairoTime.day(snapshot.serverNow)) {
      unawaited(sync());
    }
  }

  /// Returns the refusal, or null when the call worked. A changed price also
  /// reloads, so the page shows the price the server wants.
  Future<SeasonRefusal?> _submit(
    ResultFuture<SeasonSnapshot> Function() request, {
    bool saving = false,
  }) {
    final userId = _userId;
    final version = _accountVersion;
    if (userId == null || !_isCurrent(userId, version)) {
      return Future.value(SeasonRefusal.unavailable);
    }
    // Serialize reads and writes so the newest action sees the latest answer.
    final done = _queue.then<SeasonRefusal?>((_) async {
      if (!_isCurrent(userId, version)) return SeasonRefusal.unavailable;
      emit(state.copyWith(isLoading: !saving, isSaving: saving));
      try {
        final result = await request();
        if (!_isCurrent(userId, version)) return SeasonRefusal.unavailable;
        return await result.fold<Future<SeasonRefusal?>>(
          (failure) async {
            final refusal = failure is SeasonFailure
                ? failure.refusal
                : SeasonRefusal.unavailable;
            if (refusal == SeasonRefusal.missing) _missing = true;
            emit(state.copyWith(isLoading: false, isSaving: false));
            return refusal;
          },
          (snapshot) async {
            await _accept(userId, version, snapshot);
            return null;
          },
        );
      } catch (_) {
        if (!_isCurrent(userId, version)) return SeasonRefusal.unavailable;
        emit(state.copyWith(isLoading: false, isSaving: false));
        return SeasonRefusal.unavailable;
      }
    });
    _queue = done;
    return done.then((refusal) {
      if (refusal == SeasonRefusal.priceChanged) unawaited(sync());
      return refusal;
    });
  }

  bool _isCurrent(String userId, int version) =>
      !isClosed && version == _accountVersion && userId == _users.currentUserId;

  Future<void> _accept(
    String userId,
    int version,
    SeasonSnapshot snapshot,
  ) async {
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } catch (_) {
      // Keep celebrations usable for the current session.
    }
    if (!_isCurrent(userId, version)) return;
    final celebrations = [...state.celebrations];
    void add(SeasonCelebration celebration) {
      if (!celebrations.contains(celebration)) celebrations.add(celebration);
    }

    for (final milestone in snapshot.delta.milestones) {
      if (SeasonCatalog.knowsSeason(milestone.seasonId)) {
        add(SeasonCelebration.milestone(milestone.seasonId, milestone.step));
      }
    }
    for (final season in snapshot.seasons) {
      for (final item in season.items) {
        if (item.kind != SeasonItemKind.legendary || !item.owned) continue;
        final key = 'season.seen.$userId.${season.id}.${item.id}';
        if (preferences?.getBool(key) == true || !_seen.add(key)) continue;
        add(SeasonCelebration.legendary(season.id, item.id));
      }
    }
    _syncedAt = _now();
    emit(
      SeasonState(
        snapshot: snapshot,
        celebrations: List.unmodifiable(celebrations),
        unseenCoins: state.unseenCoins + snapshot.delta.coins,
        unseenSteps: state.unseenSteps + snapshot.delta.steps,
      ),
    );
  }

  /// Drops the celebration that was just shown. A legendary is remembered on
  /// the device, so it is not shown again after the app restarts.
  void acknowledgeCelebration() {
    final shown = state.celebrations.firstOrNull;
    if (shown == null) return;
    final userId = _userId;
    if (shown.isLegendary && userId != null) {
      unawaited(
        _remember('season.seen.$userId.${shown.seasonId}.${shown.itemId}'),
      );
    }
    emit(
      state.copyWith(
        celebrations: List.unmodifiable(state.celebrations.skip(1)),
      ),
    );
  }

  Future<void> _remember(String key) async {
    try {
      await (await SharedPreferences.getInstance()).setBool(key, true);
    } catch (_) {
      // Deduplication still works until the app is closed.
    }
  }

  /// The road page has told the player about the daily gain.
  void acknowledgeGains() {
    if (state.unseenCoins == 0 && state.unseenSteps == 0) return;
    emit(state.copyWith(unseenCoins: 0, unseenSteps: 0));
  }

  @override
  Future<void> close() async {
    _accountVersion++;
    await _accounts.cancel();
    await super.close();
  }
}
