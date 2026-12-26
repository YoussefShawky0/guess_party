import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';

void main() {
  test('a failed SDK start can be tried again', () async {
    var calls = 0;
    final coordinator = MobileAdsCoordinator.withSdk(
      configure: (_) async {},
      initialize: () async {
        if (++calls == 1) throw StateError('no connection');
      },
    );

    await expectLater(coordinator.start(), throwsStateError);
    await coordinator.start();
    await coordinator.start();

    expect(calls, 2);
  });

  test('the teen setting is applied before the SDK starts', () async {
    final steps = <String>[];
    RequestConfiguration? applied;
    final coordinator = MobileAdsCoordinator.withSdk(
      configure: (configuration) async {
        applied = configuration;
        steps.add('configure');
      },
      initialize: () async => steps.add('initialize'),
    );

    await coordinator.start();

    expect(steps, ['configure', 'initialize']);
    expect(applied!.ageRestrictedTreatment, AgeRestrictedTreatment.teen);
    expect(applied!.maxAdContentRating, MaxAdContentRating.t);
  });

  test('the under-age flags stay unset: ages are unknown', () {
    final configuration = MobileAdsCoordinator.requestConfiguration;

    // ignore: deprecated_member_use
    expect(configuration.tagForUnderAgeOfConsent, isNull);
    // ignore: deprecated_member_use
    expect(configuration.tagForChildDirectedTreatment, isNull);
  });

  test('no ad SDK starts when the setting cannot be applied', () async {
    var initialized = 0;
    var configured = 0;
    final coordinator = MobileAdsCoordinator.withSdk(
      configure: (_) async {
        if (++configured == 1) throw StateError('platform error');
      },
      initialize: () async => initialized++,
    );

    await expectLater(coordinator.start(), throwsStateError);
    expect(initialized, 0);

    await coordinator.start();
    expect(initialized, 1);
  });
}
