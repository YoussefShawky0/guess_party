import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/mobile_ads_coordinator.dart';

void main() {
  test('a failed SDK start can be tried again', () async {
    var calls = 0;
    final coordinator = MobileAdsCoordinator(
      initialize: () async {
        if (++calls == 1) throw StateError('no connection');
      },
    );

    await expectLater(coordinator.start(), throwsStateError);
    await coordinator.start();
    await coordinator.start();

    expect(calls, 2);
  });
}
