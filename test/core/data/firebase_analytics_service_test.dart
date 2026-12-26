import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/firebase_analytics_service.dart';
import 'package:guess_party/core/services/analytics_service.dart';

void main() {
  test('events are dropped until collection is on, and again after', () async {
    final firebase = _FakeFirebase();
    final service = FirebaseAnalyticsService(analytics: firebase);
    const event = RoomJoinedEvent();

    await service.log(event);
    expect(firebase.logged, 0, reason: 'before the player agrees');

    await service.setCollectionEnabled(true);
    await service.log(event);
    expect(firebase.logged, 1);

    await service.setCollectionEnabled(false);
    await service.log(event);
    expect(
      firebase.logged,
      1,
      reason: 'not queued, not sent after withdrawing',
    );
    expect(firebase.collection, [true, false]);
  });
}

class _FakeFirebase implements FirebaseAnalytics {
  int logged = 0;
  final collection = <bool>[];

  @override
  Future<void> setAnalyticsCollectionEnabled(bool enabled) async =>
      collection.add(enabled);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #logEvent) {
      logged++;
      return Future<void>.value();
    }
    return super.noSuchMethod(invocation);
  }
}
