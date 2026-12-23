import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/services/store_service.dart';

abstract interface class RewardedAdGateway {
  Future<LoadedRewardedAd> load(String adUnitId);
}

abstract interface class LoadedRewardedAd {
  Future<void> show({
    required VoidCallback onEarned,
    required VoidCallback onClosed,
    required VoidCallback onFailed,
  });

  Future<void> dispose();
}

abstract interface class AvatarTrialStorage {
  Future<AvatarTrialSnapshot> load(String userId);
  Future<void> save(String userId, AvatarTrialSnapshot snapshot);
}

class GoogleAvatarTrialService
    with WidgetsBindingObserver
    implements AvatarTrialService {
  GoogleAvatarTrialService({
    required String adUnitId,
    required AdConsentService consent,
    required StoreService store,
    required CurrentUserSource users,
    required ServerClock serverClock,
    required RewardedAdGateway ads,
    required AvatarTrialStorage storage,
    required MobileAdsCoordinator coordinator,
    DateTime Function() now = DateTime.now,
    WidgetsBinding? binding,
    Duration loadTimeout = const Duration(seconds: 10),
    Duration clockTimeout = const Duration(seconds: 2),
  }) : _adUnitId = adUnitId,
       _consent = consent,
       _store = store,
       _users = users,
       _serverClock = serverClock,
       _ads = ads,
       _storage = storage,
       _coordinator = coordinator,
       _now = now,
       _binding = binding,
       _loadTimeout = loadTimeout,
       _clockTimeout = clockTimeout;

  static const _trialDuration = Duration(hours: 24);
  static const _empty = AvatarTrialSnapshot(ready: true);

  final String _adUnitId;
  final AdConsentService _consent;
  final StoreService _store;
  final CurrentUserSource _users;
  final ServerClock _serverClock;
  final RewardedAdGateway _ads;
  final AvatarTrialStorage _storage;
  final MobileAdsCoordinator _coordinator;
  final DateTime Function() _now;
  final WidgetsBinding? _binding;
  final Duration _loadTimeout;
  final Duration _clockTimeout;
  final _changes = StreamController<AvatarTrialSnapshot>.broadcast();
  // Keep grants for this app session even if a preference write failed.
  final _sessionGrants = <String, AvatarTrialSnapshot>{};

  AvatarTrialSnapshot _current = const AvatarTrialSnapshot();
  StreamSubscription<String?>? _userChanges;
  Future<void>? _initialization;
  Future<void>? _accountLoad;
  String? _userId;
  int _accountVersion = 0;
  Timer? _expiryTimer;
  bool _watching = false;
  bool _disposed = false;

  @override
  Stream<AvatarTrialSnapshot> get changes => _changes.stream;

  @override
  AvatarTrialSnapshot get current {
    _syncAccount();
    _checkExpiry();
    return _current;
  }

  @override
  Future<void> initialize() => _initialization ??= _initialize();

  Future<void> _initialize() async {
    if (_disposed) return;
    _binding?.addObserver(this);
    _userChanges = _users.userIdChanges.listen(
      _loadFor,
      onError: (Object _) {},
    );
    await _syncAccount();
  }

  Future<void>? _syncAccount() => _loadFor(_users.currentUserId);

  Future<void>? _loadFor(String? userId) {
    if (_disposed) return null;
    if (_accountVersion != 0 && userId == _userId) return _accountLoad;

    _userId = userId;
    final version = ++_accountVersion;
    _publish(
      userId == null ? _empty : const AvatarTrialSnapshot(),
      force: true,
    );
    return _accountLoad = userId == null ? null : _loadAccount(userId, version);
  }

  Future<void> _loadAccount(String userId, int version) async {
    var saved = _empty;
    try {
      saved = await _storage.load(userId);
    } catch (_) {
      // A failed read has the same result as an empty account.
    }
    if (_disposed ||
        _accountVersion != version ||
        _users.currentUserId != userId) {
      return;
    }
    final snapshot = _sessionGrants[userId] ?? saved;
    _publish(
      AvatarTrialSnapshot(
        ready: true,
        active: snapshot.active,
        tried: snapshot.tried,
      ),
    );
  }

  void _publish(AvatarTrialSnapshot snapshot, {bool force = false}) {
    if (_disposed) return;
    _expiryTimer?.cancel();
    final active = snapshot.active;
    if (active != null) {
      final remaining = active.expiresAt.difference(_now().toUtc());
      if (remaining > Duration.zero) {
        _expiryTimer = Timer(remaining, () => _checkExpiry(reschedule: true));
      } else {
        snapshot = AvatarTrialSnapshot(
          ready: snapshot.ready,
          tried: snapshot.tried,
        );
      }
    }
    if (!force && snapshot == _current) return;
    _current = snapshot;
    _changes.add(snapshot);
  }

  void _checkExpiry({bool reschedule = false}) {
    final active = _current.active;
    if (_disposed || active == null) return;
    if (reschedule || !active.expiresAt.isAfter(_now().toUtc())) {
      _publish(_current);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _syncAccount();
      _checkExpiry(reschedule: true);
    }
  }

  @override
  bool canOffer(String avatarId) {
    final snapshot = current;
    final pack = StoreSnapshot.productForAvatar(avatarId);
    if (_disposed ||
        _adUnitId.isEmpty ||
        _userId == null ||
        pack == null ||
        !snapshot.ready ||
        snapshot.active != null ||
        snapshot.tried.contains(avatarId)) {
      return false;
    }
    final store = _store.current;
    return store.ownership != OwnershipStatus.checking &&
        !store.has(pack) &&
        !store.pending.contains(pack) &&
        !store.pending.contains(StoreProduct.partyPass) &&
        store.buying != pack &&
        store.buying != StoreProduct.partyPass;
  }

  @override
  Future<AvatarTrialResult> watch(
    String avatarId, {
    bool Function()? isCancelled,
  }) async {
    const unavailable = AvatarTrialResult.unavailable;
    if (_watching || _coordinator.isShowing || !canOffer(avatarId)) {
      return unavailable;
    }
    final userId = _userId!;
    final accountVersion = _accountVersion;
    final tried = _current.tried;
    _watching = true;
    LoadedRewardedAd? ad;
    try {
      if (!await _consent.gather() || _disposed) return unavailable;
      if (isCancelled?.call() ?? false) return AvatarTrialResult.dismissed;
      ad = await _loadAd();
      if (isCancelled?.call() ?? false) return AvatarTrialResult.dismissed;
      if (!canOffer(avatarId) || _accountVersion != accountVersion) {
        return unavailable;
      }
      final release = _coordinator.tryAcquire();
      if (release == null) return unavailable;

      final closed = Completer<bool>();
      var earned = false;
      Future<void>? saving;
      void finish({required bool failed}) {
        if (closed.isCompleted) return;
        release();
        closed.complete(failed);
      }

      try {
        unawaited(
          ad
              .show(
                onEarned: () {
                  if (closed.isCompleted || earned) return;
                  earned = true;
                  saving = _grant(userId, avatarId, tried);
                },
                onClosed: () => finish(failed: false),
                onFailed: () => finish(failed: true),
              )
              .catchError((Object _) => finish(failed: true)),
        );
      } catch (_) {
        finish(failed: true);
      }
      final failed = await closed.future;
      if (saving case final save?) {
        await save;
        return !_disposed && _users.currentUserId == userId
            ? AvatarTrialResult.earned
            : unavailable;
      }
      return failed ? unavailable : AvatarTrialResult.dismissed;
    } catch (_) {
      return unavailable;
    } finally {
      if (ad != null) unawaited(_disposeAd(ad));
      _watching = false;
    }
  }

  Future<LoadedRewardedAd> _loadAd() async {
    var timedOut = false;
    final load = _coordinator.start().then((_) async {
      if (timedOut || _disposed) throw StateError('Ad request ended');
      final ad = await _ads.load(_adUnitId);
      if (timedOut) unawaited(_disposeAd(ad));
      return ad;
    });
    return load.timeout(
      _loadTimeout,
      onTimeout: () {
        timedOut = true;
        throw TimeoutException('Rewarded ad loading timed out');
      },
    );
  }

  Future<void> _grant(String userId, String avatarId, Set<String> tried) {
    final snapshot = AvatarTrialSnapshot(
      ready: true,
      active: AvatarTrial(
        avatarId: avatarId,
        expiresAt: _now().toUtc().add(_trialDuration),
      ),
      tried: Set.unmodifiable({...tried, avatarId}),
    );
    final saved = _save(userId, snapshot);
    _recordGrant(userId, snapshot);
    unawaited(_correctExpiry(userId, snapshot, saved));
    return saved;
  }

  Future<void> _correctExpiry(
    String userId,
    AvatarTrialSnapshot original,
    Future<void> saved,
  ) async {
    final DateTime serverTime;
    try {
      serverTime = await _serverClock.getServerTime().timeout(_clockTimeout);
    } catch (_) {
      return;
    }
    await saved;
    if (!identical(_sessionGrants[userId], original)) return;
    final corrected = AvatarTrialSnapshot(
      ready: true,
      active: AvatarTrial(
        avatarId: original.active!.avatarId,
        expiresAt: serverTime.toUtc().add(_trialDuration),
      ),
      tried: original.tried,
    );
    final correctionSaved = _save(userId, corrected);
    _recordGrant(userId, corrected);
    await correctionSaved;
  }

  void _recordGrant(String userId, AvatarTrialSnapshot snapshot) {
    _sessionGrants[userId] = snapshot;
    if (_disposed || _users.currentUserId != userId) return;
    _syncAccount();
    if (_current.ready) _publish(snapshot);
  }

  Future<void> _save(String userId, AvatarTrialSnapshot snapshot) async {
    try {
      await _storage.save(userId, snapshot);
    } catch (_) {
      // The in-memory grant remains usable for this session.
    }
  }

  Future<void> _disposeAd(LoadedRewardedAd ad) async {
    try {
      await ad.dispose();
    } catch (_) {
      // Cleanup cannot change a watch result.
    }
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _binding?.removeObserver(this);
    _expiryTimer?.cancel();
    await _userChanges?.cancel();
    await _changes.close();
  }
}
