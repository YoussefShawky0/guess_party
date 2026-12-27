/// What the player chose about sending usage data and crash reports.
/// [notAsked] counts as off: nothing is sent until the player agrees.
enum UsageConsent { notAsked, agreed, declined }

abstract interface class UsageConsentService {
  UsageConsent get current;

  /// Emits after every choice, including a repeat of the same one.
  Stream<UsageConsent> get changes;

  /// Saves the choice and applies it at once. Never throws.
  Future<void> choose({required bool agreed});
}

extension UsageConsentChoice on UsageConsentService {
  bool get agreed => current == UsageConsent.agreed;

  /// True until the player has answered once: what an ask screen checks.
  bool get needsAnswer => current == UsageConsent.notAsked;
}
