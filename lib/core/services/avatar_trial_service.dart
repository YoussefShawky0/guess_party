import 'package:equatable/equatable.dart';

/// One paid avatar unlocked for a day by watching one ad.
class AvatarTrial extends Equatable {
  const AvatarTrial({required this.avatarId, required this.expiresAt});

  final String avatarId;

  /// UTC.
  final DateTime expiresAt;

  @override
  List<Object?> get props => [avatarId, expiresAt];
}

class AvatarTrialSnapshot extends Equatable {
  const AvatarTrialSnapshot({
    this.ready = false,
    this.active,
    this.tried = const {},
  });

  /// False until the saved trials of the signed-in account are loaded. Never
  /// take an avatar away while this is false.
  final bool ready;

  /// The running trial of the signed-in account. Null once it has expired.
  final AvatarTrial? active;

  /// Every avatar this account has tried, [active] included.
  final Set<String> tried;

  bool isActive(String avatarId) => active?.avatarId == avatarId;

  @override
  List<Object?> get props => [ready, active, tried];
}

enum AvatarTrialResult {
  /// The reward was earned and saved for the account that started the ad.
  earned,

  /// The ad was closed before the reward.
  dismissed,

  /// No ad could be shown, or the offer is not valid any more.
  unavailable,
}

/// Separate from the store on purpose: what Google Play says is owned must
/// never mix with something that expires. One instance lives as long as the
/// app, so a reward is kept even if the screen that asked for it is gone.
abstract interface class AvatarTrialService {
  AvatarTrialSnapshot get current;

  /// Broadcast. Emits after every change of [current]: loaded, earned,
  /// expired, or another account signed in.
  Stream<AvatarTrialSnapshot> get changes;

  /// Never throws and never needs to be awaited.
  Future<void> initialize();

  /// Whether [avatarId] may be offered now: a paid avatar in a pack that is
  /// not owned, pending or in checkout; no trial running; never tried by this
  /// account; ads configured.
  bool canOffer(String avatarId);

  /// Loads and shows one rewarded ad. Completes when the ad is closed. Checks
  /// [canOffer] again right before showing. Never throws.
  ///
  /// Loading takes seconds. [isCancelled] is asked once it is done: when true
  /// (the player left the screen) the ad is dropped, never shown over whatever
  /// is open now, and the result is [AvatarTrialResult.dismissed].
  Future<AvatarTrialResult> watch(
    String avatarId, {
    bool Function()? isCancelled,
  });

  Future<void> dispose();
}

/// No rewarded ad in this build or on this platform.
class DisabledAvatarTrialService implements AvatarTrialService {
  const DisabledAvatarTrialService();

  @override
  AvatarTrialSnapshot get current => const AvatarTrialSnapshot(ready: true);

  @override
  Stream<AvatarTrialSnapshot> get changes => const Stream.empty();

  @override
  Future<void> initialize() async {}

  @override
  bool canOffer(String avatarId) => false;

  @override
  Future<AvatarTrialResult> watch(
    String avatarId, {
    bool Function()? isCancelled,
  }) async => AvatarTrialResult.unavailable;

  @override
  Future<void> dispose() async {}
}
