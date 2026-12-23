import 'dart:async';

import 'package:guess_party/core/services/avatar_trial_service.dart';

/// A trial service the test drives by hand. [watch] waits until the test calls
/// [finishWatch]. Streams are synchronous broadcasts.
class FakeAvatarTrialService implements AvatarTrialService {
  FakeAvatarTrialService({
    AvatarTrialSnapshot initial = const AvatarTrialSnapshot(ready: true),
    this.offerable = const {},
  }) : _current = initial;

  AvatarTrialSnapshot _current;
  final _changes = StreamController<AvatarTrialSnapshot>.broadcast(sync: true);

  /// Avatars [canOffer] says yes to.
  Set<String> offerable;

  /// Every avatar passed to [canOffer] and [watch].
  final asked = <String>[];
  final watched = <String>[];
  Completer<AvatarTrialResult>? _watch;

  /// What the caller of the last [watch] passed.
  bool Function()? isCancelled;

  @override
  AvatarTrialSnapshot get current => _current;

  @override
  Stream<AvatarTrialSnapshot> get changes => _changes.stream;

  void emit(AvatarTrialSnapshot snapshot) {
    _current = snapshot;
    _changes.add(snapshot);
  }

  /// Ends the ad that [watch] is showing. Like the real service, an earned
  /// reward is saved before [watch] completes.
  void finishWatch(AvatarTrialResult result) {
    if (result == AvatarTrialResult.earned && watched.isNotEmpty) {
      final id = watched.last;
      emit(
        AvatarTrialSnapshot(
          ready: true,
          active: AvatarTrial(
            avatarId: id,
            expiresAt: DateTime.now().toUtc().add(const Duration(hours: 24)),
          ),
          tried: {..._current.tried, id},
        ),
      );
    }
    _watch?.complete(result);
  }

  @override
  Future<void> initialize() async {}

  @override
  bool canOffer(String avatarId) {
    asked.add(avatarId);
    return offerable.contains(avatarId);
  }

  @override
  Future<AvatarTrialResult> watch(
    String avatarId, {
    bool Function()? isCancelled,
  }) {
    this.isCancelled = isCancelled;
    watched.add(avatarId);
    return (_watch = Completer<AvatarTrialResult>()).future;
  }

  @override
  Future<void> dispose() => _changes.close();
}
