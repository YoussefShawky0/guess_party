import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/presentation/cubit/game_retry_scheduler.dart';

void main() {
  testWidgets('completes after the delay', (tester) async {
    final scheduler = GameRetryScheduler();
    var completed = false;
    scheduler.wait(const Duration(seconds: 2)).then((_) => completed = true);

    await tester.pump(const Duration(seconds: 1));
    expect(completed, isFalse);

    await tester.pump(const Duration(seconds: 1));
    expect(completed, isTrue);
  });

  testWidgets('dispose completes pending waits in order and cancels timers', (
    tester,
  ) async {
    final scheduler = GameRetryScheduler();
    final completed = <int>[];
    scheduler.wait(const Duration(seconds: 2)).then((_) => completed.add(1));
    scheduler.wait(const Duration(seconds: 1)).then((_) => completed.add(2));

    scheduler.dispose();
    await tester.pump();

    expect(completed, [1, 2]);
  });

  testWidgets('wait after dispose completes without advancing time', (
    tester,
  ) async {
    final scheduler = GameRetryScheduler()..dispose();
    var completed = false;
    scheduler.wait(const Duration(seconds: 1)).then((_) => completed = true);

    await tester.pump();

    expect(completed, isTrue);
  });
}
