import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/data/usage_data_controller.dart';
import 'package:guess_party/core/observability/telemetry_scrubber.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Starts and closes Sentry on request. Without a DSN it does nothing.
class SentryCrashReporter implements CrashReporter {
  SentryCrashReporter(this._config);

  final AppConfig _config;

  @override
  Future<void> start() async {
    if (!_config.isSentryEnabled || Sentry.isEnabled) return;
    await SentryFlutter.init((options) => configureSentry(options, _config));
  }

  @override
  Future<void> stop() async {
    if (Sentry.isEnabled) await Sentry.close();
  }
}

void configureSentry(SentryFlutterOptions options, AppConfig config) {
  const scrubber = TelemetryScrubber();
  options.dsn = config.sentryDsn;
  options.environment = config.environment.name;
  options.release = config.sentryRelease;
  options.dist = config.sentryDist;
  options.tracesSampleRate = config.sentryTracesSampleRate;
  options.sendDefaultPii = false;
  options.beforeSend = scrubber.scrubEvent;
  options.beforeBreadcrumb = scrubber.scrubBreadcrumb;
}
