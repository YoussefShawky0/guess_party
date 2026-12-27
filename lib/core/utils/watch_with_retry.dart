import 'dart:async';
import 'dart:math';

import 'package:guess_party/core/utils/error_handler.dart';

/// Maps every event of the stream made by [streamFactory] with [eventMapper].
/// When the stream fails, ends, or the mapping throws, it subscribes again
/// after a growing delay (3s doubling up to 30s, plus jitter) and reports the
/// cause. After [maxRetries] failures in a row it adds an error and closes.
/// A delivered event resets the count. The source is paused while an event is
/// being mapped, so events keep their order.
Stream<T> watchWithRetry<S, T>({
  required Stream<S> Function() streamFactory,
  required FutureOr<T> Function(S event) eventMapper,
  required String operationName,
  Map<String, Object?> logData = const {},
  int maxRetries = 10,
}) {
  late final StreamController<T> controller;
  StreamSubscription<S>? innerSubscription;
  Timer? retryTimer;
  var retryCount = 0;
  var cancelled = false;
  var retryScheduled = false;

  const baseDelay = Duration(seconds: 3);
  const maxDelay = Duration(seconds: 30);

  Duration retryDelay(int attempt) {
    final multiplier = 1 << attempt.clamp(0, 4);
    final exponentialMilliseconds = baseDelay.inMilliseconds * multiplier;
    final cappedMilliseconds = min(
      exponentialMilliseconds,
      maxDelay.inMilliseconds,
    );
    final jitterMilliseconds = Random().nextInt(
      (cappedMilliseconds * 0.2).round() + 1,
    );
    return Duration(
      milliseconds: min(
        cappedMilliseconds + jitterMilliseconds,
        maxDelay.inMilliseconds,
      ),
    );
  }

  Future<void> cancelInnerSubscription() async {
    final subscription = innerSubscription;
    innerSubscription = null;
    if (subscription != null) await subscription.cancel();
  }

  late void Function() subscribe;

  Future<void> scheduleRetry({Object? error, StackTrace? stackTrace}) async {
    if (cancelled || controller.isClosed || retryScheduled) return;
    retryScheduled = true;
    await cancelInnerSubscription();
    if (cancelled || controller.isClosed) return;

    if (retryCount >= maxRetries) {
      controller.addError(
        StateError(
          '$operationName: max retries ($maxRetries) exceeded'
          '${error == null ? '' : ': $error'}',
        ),
        stackTrace,
      );
      await controller.close();
      return;
    }

    retryCount++;
    final delay = retryDelay(retryCount - 1);
    await ErrorHandler.reportException(
      error ?? StateError('$operationName stream ended unexpectedly'),
      stackTrace: stackTrace,
      operation: '$operationName.subscribe',
      data: {
        ...logData,
        'retryAttempt': retryCount,
        'maxRetries': maxRetries,
        'retryDelayMs': delay.inMilliseconds,
      },
    );

    if (cancelled || controller.isClosed) return;
    retryTimer = Timer(delay, () {
      retryScheduled = false;
      if (!cancelled && !controller.isClosed) subscribe();
    });
  }

  subscribe = () {
    if (cancelled || controller.isClosed) return;
    try {
      innerSubscription = streamFactory().listen(
        (event) async {
          if (cancelled || controller.isClosed) return;
          innerSubscription?.pause();
          retryCount = 0;
          try {
            final mapped = await eventMapper(event);
            if (!cancelled && !controller.isClosed) controller.add(mapped);
          } catch (error, stackTrace) {
            await scheduleRetry(error: error, stackTrace: stackTrace);
          } finally {
            if (!cancelled) innerSubscription?.resume();
          }
        },
        onError: (Object error, StackTrace stackTrace) {
          unawaited(scheduleRetry(error: error, stackTrace: stackTrace));
        },
        onDone: () => unawaited(scheduleRetry()),
        cancelOnError: true,
      );
    } catch (error, stackTrace) {
      unawaited(scheduleRetry(error: error, stackTrace: stackTrace));
    }
  };

  controller = StreamController<T>(
    onListen: subscribe,
    onCancel: () async {
      cancelled = true;
      retryTimer?.cancel();
      retryTimer = null;
      await cancelInnerSubscription();
    },
  );
  return controller.stream;
}
