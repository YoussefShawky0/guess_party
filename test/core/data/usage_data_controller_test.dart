import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/data/sentry_crash_reporter.dart';
import 'package:guess_party/core/data/stored_usage_consent_service.dart';
import 'package:guess_party/core/data/usage_data_controller.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences preferences;
  late StoredUsageConsentService consent;
  late _Reporter reporter;
  late List<bool> analytics;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    preferences = await SharedPreferences.getInstance();
    consent = StoredUsageConsentService(preferences);
    reporter = _Reporter();
    analytics = [];
  });

  UsageDataController controller({bool allowedByBuild = true}) =>
      UsageDataController(
        consent: consent,
        crashReporter: reporter,
        analyticsAllowedByBuild: allowedByBuild,
        setAnalyticsCollection: (enabled) async => analytics.add(enabled),
      );

  test('by default nothing is collected and Sentry stays closed', () async {
    await controller().start();

    expect(analytics, [false], reason: 'set explicitly, never left native');
    expect(reporter.running, isFalse);
    expect(reporter.starts, 0);
  });

  test('agreeing starts both at once, withdrawing stops both', () async {
    final usage = controller();
    await usage.start();

    await consent.choose(agreed: true);
    await _settle();
    expect(analytics.last, isTrue);
    expect(reporter.running, isTrue);

    await consent.choose(agreed: false);
    await _settle();
    expect(analytics.last, isFalse);
    expect(reporter.running, isFalse);
    await usage.dispose();
  });

  test('a saved agreement is applied after a restart', () async {
    await consent.choose(agreed: true);
    final restarted = StoredUsageConsentService(preferences);
    consent = restarted;

    await controller().start();

    expect(analytics, [true]);
    expect(reporter.running, isTrue);
  });

  test('a saved refusal stays off after a restart', () async {
    await consent.choose(agreed: false);
    consent = StoredUsageConsentService(preferences);

    await controller().start();

    expect(analytics, [false]);
    expect(reporter.running, isFalse);
  });

  test('development builds keep analytics off even after agreeing', () async {
    await consent.choose(agreed: true);

    await controller(allowedByBuild: false).start();

    expect(analytics, [false]);
    expect(reporter.running, isTrue);
  });

  test('quick taps end in the last choice', () async {
    final usage = controller();
    await usage.start();

    await consent.choose(agreed: true);
    await consent.choose(agreed: false);
    await consent.choose(agreed: true);
    await _settle();

    expect(reporter.running, isTrue);
    expect(reporter.overlapped, isFalse);
    await usage.dispose();
  });

  test('a failing reporter never reaches the caller', () async {
    reporter.fail = true;
    await consent.choose(agreed: true);

    await controller().start();

    expect(analytics, [true]);
  });

  test('Sentry options follow the build and keep data out', () {
    final options = SentryFlutterOptions();
    const config = AppConfig(
      environment: AppEnvironment.production,
      distribution: AppDistribution.play,
      supabaseUrl: 'https://example.supabase.co',
      supabasePublishableKey: 'sb_publishable_test',
      sentryDsn: 'https://key@example.invalid/1',
      sentryTracesSampleRate: 0,
      sentryRelease: 'guess_party@1',
      sentryDist: '1',
    );

    configureSentry(options, config);

    expect(options.dsn, config.sentryDsn);
    expect(options.tracesSampleRate, 0);
    expect(options.sendDefaultPii, isFalse);
    expect(options.beforeSend, isNotNull);
    expect(options.beforeBreadcrumb, isNotNull);
  });
}

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 10));

class _Reporter implements CrashReporter {
  bool running = false;
  bool fail = false;
  bool overlapped = false;
  bool _busy = false;
  int starts = 0;

  Future<void> _change(bool run) async {
    if (_busy) overlapped = true;
    _busy = true;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    running = run;
    _busy = false;
    if (fail) throw StateError('native failure');
  }

  @override
  Future<void> start() {
    starts++;
    return _change(true);
  }

  @override
  Future<void> stop() => _change(false);
}
