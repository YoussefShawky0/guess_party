import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/stored_usage_consent_service.dart';
import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<SharedPreferences> prefs([Map<String, Object> saved = const {}]) {
    SharedPreferences.setMockInitialValues(saved);
    return SharedPreferences.getInstance();
  }

  test('nothing is sent before the player answers', () async {
    final service = StoredUsageConsentService(await prefs());

    expect(service.current, UsageConsent.notAsked);
    expect(service.agreed, isFalse);
    expect(service.needsAnswer, isTrue);
  });

  test(
    'agreeing and withdrawing take effect at once and are announced',
    () async {
      final service = StoredUsageConsentService(await prefs());
      final seen = <UsageConsent>[];
      service.changes.listen(seen.add);

      final agreeing = service.choose(agreed: true);
      expect(service.agreed, isTrue);
      await agreeing;
      await service.choose(agreed: false);
      await Future<void>.delayed(Duration.zero);

      expect(service.current, UsageConsent.declined);
      expect(service.needsAnswer, isFalse);
      expect(seen, [UsageConsent.agreed, UsageConsent.declined]);
    },
  );

  test('the choice survives a restart', () async {
    final preferences = await prefs();
    await StoredUsageConsentService(preferences).choose(agreed: true);
    expect(StoredUsageConsentService(preferences).agreed, isTrue);

    await StoredUsageConsentService(preferences).choose(agreed: false);
    final restarted = StoredUsageConsentService(preferences);
    expect(restarted.current, UsageConsent.declined);
  });

  test('an unreadable saved value counts as not asked', () async {
    final service = StoredUsageConsentService(
      await prefs({StoredUsageConsentService.key: 'maybe'}),
    );

    expect(service.current, UsageConsent.notAsked);
  });

  test('without preferences the choice lasts for the session', () async {
    final service = StoredUsageConsentService(null);
    expect(service.agreed, isFalse);

    await service.choose(agreed: true);

    expect(service.agreed, isTrue);
  });
}
