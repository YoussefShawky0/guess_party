import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/remote_app_version_service.dart';

import '../../helpers/app_version_fakes.dart';

void main() {
  late FakeMinimumVersionRemote remote;
  late DateTime clock;
  late int notifications;

  setUp(() {
    remote = FakeMinimumVersionRemote();
    clock = DateTime(2027);
    notifications = 0;
  });

  RemoteAppVersionService create({
    String? installed = '1.1.1',
    String? platform = 'android',
    Duration firstTimeout = const Duration(seconds: 2),
  }) {
    final service = RemoteAppVersionService(
      remote: remote,
      installedVersion: () async => installed,
      platform: platform,
      now: () => clock,
      firstTimeout: firstTimeout,
    )..addListener(() => notifications++);
    addTearDown(service.dispose);
    return service;
  }

  test('nobody is blocked before any answer', () {
    expect(create().updateRequired, isFalse);
  });

  test('a higher minimum closes the gate and notifies once', () async {
    remote.answer = '1.2.0';
    final service = create();
    expect(await service.check(), isTrue);
    expect(service.updateRequired, isTrue);
    expect(notifications, 1);
    await service.check();
    expect(notifications, 1);
  });

  test('"0.0.0" and an equal minimum block nobody', () async {
    final service = create();
    expect(await service.check(), isTrue);
    expect(service.updateRequired, isFalse);
    remote.answer = '1.1.1';
    await service.check();
    expect(service.updateRequired, isFalse);
    expect(notifications, 0);
  });

  test('a dev suffix compares by its three numbers', () async {
    remote.answer = '1.1.1';
    final service = create(installed: '1.1.1-dev');
    await service.check();
    expect(service.updateRequired, isFalse);
  });

  test('a lowered minimum opens the gate again', () async {
    remote.answer = '1.2.0';
    final service = create();
    await service.check();
    remote.answer = '1.0.0';
    await service.check();
    expect(service.updateRequired, isFalse);
    expect(notifications, 2);
  });

  test('only the platform is sent', () async {
    final service = create(platform: 'ios');
    await service.check();
    expect(remote.platforms, ['ios']);
  });

  test('no platform or an unreadable version asks nobody', () async {
    remote.answer = '9.0.0';
    for (final service in [
      create(platform: null),
      create(installed: null),
      create(installed: 'beta'),
    ]) {
      expect(await service.check(), isFalse);
      expect(service.updateRequired, isFalse);
    }
    expect(remote.platforms, isEmpty);
  });

  group('answers that never block', () {
    for (final answer in [null, 3, 'soon', '', '2.0', true]) {
      test('a bad answer: $answer', () async {
        remote.answer = answer;
        final service = create();
        expect(await service.check(), isFalse);
        expect(service.updateRequired, isFalse);
      });
    }

    test('a missing function', () async {
      remote.failure = Exception('function does not exist');
      final service = create();
      expect(await service.check(), isFalse);
      expect(service.updateRequired, isFalse);
    });

    test('a failure keeps the last good answer', () async {
      remote.answer = '1.2.0';
      final service = create();
      await service.check();
      remote.failure = Exception('offline');
      expect(await service.check(), isFalse);
      expect(service.updateRequired, isTrue);
    });

    test('an answer after the timeout is dropped', () async {
      remote.hold = Completer<Object?>();
      final service = create(firstTimeout: const Duration(milliseconds: 20));
      expect(await service.check(), isFalse);
      remote.hold!.complete('9.0.0');
      await pumpEventQueue();
      expect(service.updateRequired, isFalse);
      expect(notifications, 0);
    });
  });

  test('two asks at once share one call', () async {
    remote.answer = '1.2.0';
    final service = create();
    final first = service.check();
    final second = service.check();
    await Future.wait([first, second]);
    expect(remote.platforms, hasLength(1));
  });

  group('on resume', () {
    test('asks when nothing has been answered yet', () async {
      create().onResume();
      await pumpEventQueue();
      expect(remote.platforms, hasLength(1));
    });

    test('does not ask before 30 minutes, asks after', () async {
      remote.answer = '1.2.0';
      final service = create();
      await service.check();
      clock = clock.add(const Duration(minutes: 30));
      service.onResume();
      await pumpEventQueue();
      expect(remote.platforms, hasLength(1));

      clock = clock.add(const Duration(minutes: 1));
      remote.answer = '1.0.0';
      service.onResume();
      await pumpEventQueue();
      expect(remote.platforms, hasLength(2));
      expect(service.updateRequired, isFalse);
    });

    test('a failed answer does not reset the 30 minutes', () async {
      final service = create();
      await service.check();
      clock = clock.add(const Duration(minutes: 31));
      remote.failure = Exception('offline');
      service.onResume();
      await pumpEventQueue();
      service.onResume();
      await pumpEventQueue();
      expect(remote.platforms, hasLength(3));
    });
  });
}
