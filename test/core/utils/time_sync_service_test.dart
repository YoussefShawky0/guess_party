import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';

class _Clock implements ServerClock {
  _Clock(this.onCall);

  final void Function(int call) onCall;
  int calls = 0;

  @override
  Future<DateTime> getServerTime() async {
    onCall(++calls);
    return DateTime.utc(2026, 7, 13);
  }
}

void main() {
  test('a wall clock ahead of the stopwatch is trusted until resync', () async {
    var wall = DateTime.utc(2026, 7, 13);
    final clock = _Clock((_) {});
    final service = TimeSyncService(clock, wallNow: () => wall);
    await service.syncWithServer();
    final before = service.serverTime;

    wall = wall.add(const Duration(hours: 1));
    expect(
      service.serverTime.difference(before),
      greaterThan(const Duration(minutes: 59)),
    );
    expect(clock.calls, 2);
  });

  test('a moved clock is not settled until the server answered', () async {
    var wall = DateTime.utc(2026, 7, 13);
    final service = TimeSyncService(_Clock((_) {}), wallNow: () => wall);
    expect(service.isSettled, isTrue);
    await service.syncWithServer();

    wall = wall.add(const Duration(minutes: 5));
    expect(service.isSettled, isFalse);
    await service.syncWithServer();
    expect(service.isSettled, isTrue);

    wall = wall.subtract(const Duration(minutes: 5));
    expect(service.isSettled, isTrue);
  });

  test('a sample is repeated when the clocks disagree during it', () async {
    var wall = DateTime.utc(2026, 7, 13);
    final clock = _Clock((call) {
      if (call == 1) wall = wall.add(const Duration(hours: 1));
    });
    final service = TimeSyncService(clock, wallNow: () => wall);

    expect(await service.syncWithServer(), isTrue);
    expect(clock.calls, 2);
  });
}
