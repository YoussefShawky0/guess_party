import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/utils/watch_with_retry.dart';

// The longest wait before a retry (see watchWithRetry).
const _maxDelay = Duration(seconds: 30);

// Reporting the failure awaits real async work, so let it finish before
// moving the fake clock.
Future<void> _settle(WidgetTester tester) async {
  await tester.runAsync(() => Future<void>.delayed(Duration.zero));
  await tester.pump();
}

void main() {
  testWidgets('maps every event of the source', (tester) async {
    final values = <String>[];
    final subscription = watchWithRetry<int, String>(
      streamFactory: () => Stream.fromIterable([1, 2, 3]),
      eventMapper: (event) async => 'v$event',
      operationName: 'test',
    ).listen(values.add);

    await tester.pump();

    expect(values, ['v1', 'v2', 'v3']);
    await subscription.cancel();
  });

  testWidgets('subscribes again after the source fails', (tester) async {
    var subscriptions = 0;
    final values = <int>[];
    final subscription = watchWithRetry<int, int>(
      streamFactory: () {
        subscriptions++;
        return subscriptions == 1
            ? Stream<int>.error(StateError('lost'))
            : Stream.value(7);
      },
      eventMapper: (event) => event,
      operationName: 'test',
    ).listen(values.add);

    await _settle(tester);
    expect(subscriptions, 1);
    expect(values, isEmpty);

    await tester.pump(_maxDelay);

    expect(subscriptions, 2);
    expect(values, [7]);
    await subscription.cancel();
  });

  testWidgets('gives up after the maximum and closes with an error', (
    tester,
  ) async {
    var subscriptions = 0;
    final errors = <Object>[];
    var done = false;
    final subscription = watchWithRetry<int, int>(
      streamFactory: () {
        subscriptions++;
        return Stream<int>.error(StateError('lost'));
      },
      eventMapper: (event) => event,
      operationName: 'watchTest',
      maxRetries: 2,
    ).listen((_) {}, onError: errors.add, onDone: () => done = true);

    for (var i = 0; i < 3; i++) {
      await _settle(tester);
      await tester.pump(_maxDelay);
    }

    expect(subscriptions, 3);
    expect(errors, hasLength(1));
    expect(
      errors.single.toString(),
      allOf(contains('watchTest'), contains('max retries (2) exceeded')),
    );
    expect(done, isTrue);
    await subscription.cancel();
  });

  testWidgets('retries when the mapper throws', (tester) async {
    var mapped = 0;
    final values = <int>[];
    final subscription = watchWithRetry<int, int>(
      streamFactory: () => Stream.value(1),
      eventMapper: (event) {
        if (++mapped == 1) throw StateError('bad event');
        return event;
      },
      operationName: 'test',
    ).listen(values.add);

    await _settle(tester);
    expect(values, isEmpty);

    await tester.pump(_maxDelay);

    expect(values, [1]);
    await subscription.cancel();
  });

  testWidgets('cancelling stops the pending retry', (tester) async {
    var subscriptions = 0;
    final subscription = watchWithRetry<int, int>(
      streamFactory: () {
        subscriptions++;
        return Stream<int>.error(StateError('lost'));
      },
      eventMapper: (event) => event,
      operationName: 'test',
    ).listen((_) {});

    await _settle(tester);
    expect(subscriptions, 1);

    await subscription.cancel();
    await tester.pump(_maxDelay * 2);

    // A timer left behind would also fail the test when it ends.
    expect(subscriptions, 1);
  });
}
