/// Ad consent (Google UMP), shared by every ad format.
abstract interface class AdConsentService {
  /// Asks for consent when the law needs it. Single flight; true when ads may
  /// be requested. Never throws.
  Future<bool> gather();

  /// Whether ads may be requested, each time the player closes the ad privacy
  /// form. A false value means loaded ads must be dropped.
  Stream<bool> get changes;

  /// Whether Settings must offer a way to change the ad privacy choice.
  Future<bool> privacyOptionsRequired();

  /// Never throws.
  Future<void> showPrivacyOptions();
}

class NoAdConsentService implements AdConsentService {
  const NoAdConsentService();

  @override
  Future<bool> gather() async => false;

  @override
  Stream<bool> get changes => const Stream.empty();

  @override
  Future<bool> privacyOptionsRequired() async => false;

  @override
  Future<void> showPrivacyOptions() async {}
}
