import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/google_ad_consent_service.dart';

void main() {
  test('concurrent consent requests share one update and result', () async {
    final gateway = _ConsentGateway();
    final service = GoogleAdConsentService(gateway: gateway);
    final first = service.gather();
    final second = service.gather();
    expect(identical(first, second), isTrue);
    expect(gateway.updates, 1);
    expect(gateway.reads, 0);
    gateway.update.complete();
    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(gateway.reads, 1);
  });

  test(
    'update failure falls back to saved consent and read errors deny ads',
    () async {
      final withSavedConsent = _ConsentGateway();
      final allowed = GoogleAdConsentService(
        gateway: withSavedConsent,
      ).gather();
      withSavedConsent.update.completeError(StateError('update'));
      expect(await allowed, isTrue);

      final noConsent = _ConsentGateway()..failReads = true;
      final denied = GoogleAdConsentService(gateway: noConsent).gather();
      noConsent.update.complete();
      expect(await denied, isFalse);
    },
  );

  test('privacy form opens only when required, once at a time', () async {
    final gateway = _ConsentGateway();
    final service = GoogleAdConsentService(gateway: gateway);
    expect(await service.privacyOptionsRequired(), isFalse);
    await service.showPrivacyOptions();
    expect(gateway.forms, 0);

    gateway.required = true;
    expect(await service.privacyOptionsRequired(), isTrue);
    final first = service.showPrivacyOptions();
    final second = service.showPrivacyOptions();
    expect(identical(first, second), isTrue);
    gateway.form.complete();
    await first;
    await second;
    expect(gateway.forms, 1);
    expect(gateway.reads, 1);

    gateway.failPrivacy = true;
    expect(await service.privacyOptionsRequired(), isFalse);
    await service.showPrivacyOptions();
    expect(gateway.forms, 1);
  });

  test('announces what the ad privacy form decided', () async {
    final gateway = _ConsentGateway()..required = true;
    final service = GoogleAdConsentService(gateway: gateway);
    final changes = <bool>[];
    service.changes.listen(changes.add);

    gateway.form.complete();
    await service.showPrivacyOptions();
    gateway.allowed = false;
    gateway.form = Completer<void>()..complete();
    await service.showPrivacyOptions();
    await Future<void>.delayed(Duration.zero);

    expect(changes, [true, false]);
    expect(await service.gather(), isFalse);
  });
}

class _ConsentGateway implements AdConsentGateway {
  final update = Completer<void>();
  var form = Completer<void>();
  bool allowed = true;
  int updates = 0;
  int reads = 0;
  int forms = 0;
  bool required = false;
  bool failReads = false;
  bool failPrivacy = false;

  @override
  Future<void> updateAndShowForm() {
    updates++;
    return update.future;
  }

  @override
  Future<bool> canRequestAds() async {
    reads++;
    if (failReads) throw StateError('read');
    return allowed;
  }

  @override
  Future<bool> privacyOptionsRequired() async {
    if (failPrivacy) throw StateError('privacy');
    return required;
  }

  @override
  Future<void> showPrivacyOptions() {
    forms++;
    return form.future;
  }
}
