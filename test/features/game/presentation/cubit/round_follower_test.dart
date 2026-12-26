import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/features/game/presentation/cubit/game_retry_scheduler.dart';
import 'package:guess_party/features/game/presentation/cubit/game_tracker.dart';
import 'package:guess_party/features/game/presentation/cubit/round_follower.dart';

void main() {
  testWidgets('three requests coalesce into two checks', (tester) async {
    final first = Completer<bool>();
    final harness = _Harness(
      (attempt) => attempt == 1 ? first.future : Future.value(true),
    );

    harness.follower.request();
    harness.follower.request();
    harness.follower.request();
    expect(harness.checks, 1);

    first.complete(true);
    await tester.pump();

    expect(harness.checks, 2);
  });

  testWidgets('requests during creation run once when creation finishes', (
    tester,
  ) async {
    final harness = _Harness((_) async => true)..creating = true;

    harness.follower.request();
    harness.follower.request();
    expect(harness.checks, 0);

    harness.creating = false;
    harness.follower.roundCreationFinished();
    await tester.pump();
    harness.follower.roundCreationFinished();

    expect(harness.checks, 1);
  });

  testWidgets('waits for both retry delays and logs when it gives up', (
    tester,
  ) async {
    final harness = _Harness((_) async => false);
    harness.follower.request();
    await tester.pump();
    expect(harness.checks, 1);
    expect(harness.tracker.breadcrumbs, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(harness.checks, 2);
    expect(harness.tracker.breadcrumbs, isEmpty);

    await tester.pump(const Duration(seconds: 1));
    expect(harness.checks, 2);

    await tester.pump(const Duration(seconds: 1));
    expect(harness.checks, 3);
    final breadcrumb = harness.tracker.breadcrumbs.single;
    expect(breadcrumb.$1, 'followRound:gaveUp');
    expect(breadcrumb.$2, {'attempts': 3});
  });

  testWidgets('no queued or new request runs after close', (tester) async {
    final first = Completer<bool>();
    final harness = _Harness((_) => first.future);
    harness.follower.request();
    harness.follower.request();

    harness.closed = true;
    harness.scheduler.dispose();
    first.complete(true);
    await tester.pump();
    harness.follower.request();
    await tester.pump();

    expect(harness.checks, 1);
  });
}

class _Harness {
  _Harness(Future<bool> Function(int) check) {
    follower = RoundFollower(
      canFollow: () => !closed && !follower.deferWhileCreating(creating),
      isClosed: () => closed,
      tryFollow: () => check(++checks),
      retryScheduler: scheduler,
      retryDelays: const [Duration(seconds: 1), Duration(seconds: 2)],
      tracker: tracker,
    );
  }

  final tracker = _Tracker();
  final scheduler = GameRetryScheduler();
  late final RoundFollower follower;
  bool creating = false;
  bool closed = false;
  int checks = 0;
}

class _Tracker extends GameTracker {
  _Tracker() : super(const NoopAnalyticsService());

  final breadcrumbs = <(String, Map<String, Object?>)>[];

  @override
  void addBreadcrumb(String message, {Map<String, Object?> data = const {}}) {
    breadcrumbs.add((message, data));
  }
}
