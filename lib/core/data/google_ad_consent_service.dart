import 'dart:async';

import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';

abstract interface class AdConsentGateway {
  Future<void> updateAndShowForm();
  Future<bool> canRequestAds();
  Future<bool> privacyOptionsRequired();
  Future<void> showPrivacyOptions();
}

class GoogleAdConsentService implements AdConsentService {
  GoogleAdConsentService({
    AdConsentGateway? gateway,
    Duration timeout = const Duration(seconds: 10),
  }) : _gateway = gateway ?? _GoogleAdConsentGateway(),
       _timeout = timeout;

  final AdConsentGateway _gateway;
  final Duration _timeout;
  final _changes = StreamController<bool>.broadcast();
  Future<bool>? _gathering;
  Future<void>? _showingPrivacyOptions;

  @override
  Stream<bool> get changes => _changes.stream;

  @override
  Future<bool> gather() => _gathering ??= _gather();

  Future<bool> _gather() async {
    try {
      await _gateway.updateAndShowForm();
    } catch (_) {
      // UMP can still allow ads based on consent saved previously.
    }
    try {
      return await _gateway.canRequestAds().timeout(_timeout);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> privacyOptionsRequired() async {
    try {
      return await _gateway.privacyOptionsRequired().timeout(_timeout);
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> showPrivacyOptions() =>
      _showingPrivacyOptions ??= _showPrivacyOptions().whenComplete(() {
        _showingPrivacyOptions = null;
      });

  Future<void> _showPrivacyOptions() async {
    try {
      await _gathering;
      if (await privacyOptionsRequired()) {
        await _gateway.showPrivacyOptions();
        final allowed = _gateway
            .canRequestAds()
            .timeout(_timeout)
            .then((allowed) => allowed, onError: (Object _) => false);
        _gathering = allowed;
        _changes.add(await allowed);
      }
    } catch (_) {
      // The app continues if UMP cannot present a form.
    }
  }
}

class _GoogleAdConsentGateway implements AdConsentGateway {
  @override
  Future<void> updateAndShowForm() async {
    final updated = Completer<bool>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      // tagForUnderAgeOfConsent stays unset on purpose: the app does not know
      // anyone's age, and must not claim players are adults or minors.
      ConsentRequestParameters(),
      () => updated.complete(true),
      (_) => updated.complete(false),
    );
    if (await updated.future) {
      await ConsentForm.loadAndShowConsentFormIfRequired((_) {});
    }
  }

  @override
  Future<bool> canRequestAds() => ConsentInformation.instance.canRequestAds();

  @override
  Future<bool> privacyOptionsRequired() async =>
      await ConsentInformation.instance.getPrivacyOptionsRequirementStatus() ==
      PrivacyOptionsRequirementStatus.required;

  @override
  Future<void> showPrivacyOptions() =>
      ConsentForm.showPrivacyOptionsForm((_) {});
}
