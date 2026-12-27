import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/rewards_snapshot.dart';
import '../../domain/repositories/rewards_repository.dart';

class RewardsState extends Equatable {
  const RewardsState({
    this.snapshot,
    this.isLoading = false,
    this.isSaving = false,
    this.errorCode,
    this.celebrations = const [],
  });

  final RewardsSnapshot? snapshot;
  final bool isLoading;
  final bool isSaving;
  final String? errorCode;
  final List<RewardItem> celebrations;

  @override
  List<Object?> get props => [
    snapshot,
    isLoading,
    isSaving,
    errorCode,
    celebrations,
  ];
}

class RewardsCubit extends Cubit<RewardsState> {
  RewardsCubit({
    required RewardsRepository repository,
    required CurrentUserSource users,
    String? Function()? currentAvatarId,
    bool Function(String)? ownsAvatar,
  }) : _repository = repository,
       _users = users,
       _currentAvatarId = currentAvatarId,
       _ownsAvatar = ownsAvatar,
       super(const RewardsState()) {
    _accounts = users.userIdChanges.listen(_changeAccount);
    _changeAccount(users.currentUserId);
  }

  final RewardsRepository _repository;
  final CurrentUserSource _users;
  final String? Function()? _currentAvatarId;
  final bool Function(String)? _ownsAvatar;
  late final StreamSubscription<String?> _accounts;
  String? _userId;
  int _accountVersion = 0;
  Timer? _expiry;
  Future<void> _queue = Future.value();
  final _seen = <String>{};

  void _changeAccount(String? userId) {
    if (isClosed || userId == _userId) return;
    _userId = userId;
    _accountVersion++;
    _expiry?.cancel();
    _queue = Future.value();
    _seen.clear();
    emit(const RewardsState());
    if (userId != null) unawaited(refresh());
  }

  RewardsSnapshot? snapshotFor(String userId) =>
      userId == _userId && _isCurrent(userId, _accountVersion)
      ? state.snapshot
      : null;

  Future<void> refresh() => _submit(_repository.getMyRewards);

  Future<void> selectFrame(FrameId frameId) =>
      _submit(() => _repository.setMyFrame(frameId), saving: true);

  Future<void> selectFlame(bool enabled, {String? fallbackAvatarId}) =>
      _submit(() async {
        if (!enabled) {
          return _repository.setMyFlame(
            false,
            fallbackAvatarId: fallbackAvatarId,
          );
        }
        final userId = _userId!;
        final version = _accountVersion;
        final fallback = await _fallback(userId, fallbackAvatarId);
        if (!_isCurrent(userId, version)) {
          throw const RewardsFailure(null);
        }
        return _repository.setMyFlame(true, fallbackAvatarId: fallback);
      }, saving: true);

  bool _isPermanent(String? id) =>
      id != null &&
      id != 'a49' &&
      (AvatarCatalog.isFree(id) || (_ownsAvatar?.call(id) ?? false));

  Future<String> _fallback(String userId, String? preferred) async {
    final current = _currentAvatarId?.call();
    final serverFallback = state.snapshot?.fallbackAvatarId;
    String? remembered;
    try {
      remembered = (await SharedPreferences.getInstance()).getString(
        'rewards.avatar.$userId',
      );
    } catch (_) {
      // Preference storage is optional for resolving a free fallback.
    }
    for (final id in [preferred, current, remembered, serverFallback]) {
      if (_isPermanent(id)) return id!;
    }
    return AvatarCatalog.defaultFor(userId);
  }

  Future<void> rememberPermanentAvatar(String userId, String? avatarId) async {
    if (_users.currentUserId != userId || !_isPermanent(avatarId)) return;
    try {
      await (await SharedPreferences.getInstance()).setString(
        'rewards.avatar.$userId',
        avatarId!,
      );
    } catch (_) {
      // Avatar selection can still succeed without local storage.
    }
  }

  Future<void> _submit(
    ResultFuture<RewardsSnapshot> Function() request, {
    bool saving = false,
  }) {
    final userId = _userId;
    final version = _accountVersion;
    if (userId == null || !_isCurrent(userId, version)) return Future.value();
    // Serialize reads and writes so the newest action sees the latest snapshot.
    return _queue = _queue.then((_) async {
      if (!_isCurrent(userId, version)) return;
      emit(
        RewardsState(
          snapshot: state.snapshot,
          isLoading: !saving,
          isSaving: saving,
          celebrations: state.celebrations,
        ),
      );
      try {
        final result = await request();
        if (!_isCurrent(userId, version)) return;
        await result.fold(
          (failure) async => _error(
            failure is RewardsFailure
                ? failure.errorCode
                : 'REWARDS_UNAVAILABLE',
          ),
          (snapshot) => _accept(userId, version, snapshot),
        );
      } catch (error) {
        if (_isCurrent(userId, version)) {
          _error(
            error is RewardsFailure ? error.errorCode : 'REWARDS_UNAVAILABLE',
          );
        }
      }
    });
  }

  bool _isCurrent(String userId, int version) =>
      !isClosed && version == _accountVersion && userId == _users.currentUserId;

  void _error(String? code) => emit(
    RewardsState(
      snapshot: state.snapshot,
      errorCode: code,
      celebrations: state.celebrations,
    ),
  );

  Future<void> _accept(
    String userId,
    int version,
    RewardsSnapshot snapshot,
  ) async {
    _expiry?.cancel();
    final flame = snapshot.item(RewardId.a49);
    final expiresAt = flame?.expiresAt;
    if (flame?.owned == true &&
        expiresAt != null &&
        expiresAt.isAfter(snapshot.serverNow)) {
      _expiry = Timer(expiresAt.difference(snapshot.serverNow), refresh);
    }
    SharedPreferences? preferences;
    try {
      preferences = await SharedPreferences.getInstance();
    } catch (_) {
      // Keep celebrations usable for the current session.
    }
    if (!_isCurrent(userId, version)) return;
    final celebrations = <RewardItem>[];
    for (final item in snapshot.items) {
      final earnedAt = item.earnedAt;
      if (!item.owned ||
          item.id == RewardId.plain ||
          earnedAt == null ||
          (item.expiresAt?.isAfter(snapshot.serverNow) == false)) {
        continue;
      }
      if (state.celebrations.contains(item)) celebrations.add(item);
      final key = _seenKey(userId, item);
      if (preferences?.getBool(key) == true || !_seen.add(key)) continue;
      if (!celebrations.contains(item)) celebrations.add(item);
    }
    emit(
      RewardsState(
        snapshot: snapshot,
        celebrations: List.unmodifiable(celebrations),
      ),
    );
  }

  static String _seenKey(String userId, RewardItem item) =>
      'rewards.seen.$userId.${item.id.name}.${item.earnedAt?.toIso8601String()}';

  /// Only a celebration that was really shown is remembered on the device: a
  /// reward found while the player is still on the game-over screen, or when
  /// the app is closed, is shown next time.
  Future<void> _rememberCelebration(String userId, RewardItem item) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool(_seenKey(userId, item), true);
    } catch (_) {
      // Deduplication still works until the app is closed.
    }
  }

  /// Drops the celebration that was just shown. The next one, if any, stays
  /// queued; `_seen` keeps a refresh from adding the same reward again.
  void acknowledgeCelebration() {
    if (state.celebrations.isEmpty) return;
    final userId = _userId;
    if (userId != null) {
      unawaited(_rememberCelebration(userId, state.celebrations.first));
    }
    emit(
      RewardsState(
        snapshot: state.snapshot,
        isLoading: state.isLoading,
        isSaving: state.isSaving,
        errorCode: state.errorCode,
        celebrations: List.unmodifiable(state.celebrations.skip(1)),
      ),
    );
  }

  @override
  Future<void> close() async {
    _accountVersion++;
    _expiry?.cancel();
    await _accounts.cancel();
    await super.close();
  }
}
