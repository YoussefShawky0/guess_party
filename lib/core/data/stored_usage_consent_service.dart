import 'dart:async';

import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the choice in [SharedPreferences], like the sound and vibration
/// switches. Without preferences the choice only lasts for this session.
class StoredUsageConsentService implements UsageConsentService {
  StoredUsageConsentService(this._preferences) : _current = _read(_preferences);

  static const key = 'privacy.usage_consent';

  final SharedPreferences? _preferences;
  final _changes = StreamController<UsageConsent>.broadcast();
  UsageConsent _current;

  @override
  UsageConsent get current => _current;

  @override
  Stream<UsageConsent> get changes => _changes.stream;

  @override
  Future<void> choose({required bool agreed}) async {
    _current = agreed ? UsageConsent.agreed : UsageConsent.declined;
    _changes.add(_current);
    try {
      await _preferences?.setString(key, _current.name);
    } catch (_) {
      // The choice still holds for this session.
    }
  }

  static UsageConsent _read(SharedPreferences? preferences) {
    try {
      final saved = preferences?.getString(key);
      return UsageConsent.values.firstWhere(
        (choice) => choice.name == saved,
        orElse: () => UsageConsent.notAsked,
      );
    } catch (_) {
      return UsageConsent.notAsked;
    }
  }
}
