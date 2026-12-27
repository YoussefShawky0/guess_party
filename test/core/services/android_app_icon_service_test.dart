import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/android_app_icon_service.dart';
import 'package:guess_party/core/services/app_icon_service.dart';

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('guess_party/app_icon');
  const service = AndroidAppIconService();

  tearDown(() {
    messenger.setMockMethodCallHandler(channel, null);
    debugDefaultTargetPlatformOverride = null;
  });

  test('supports Android only', () {
    for (final platform in TargetPlatform.values) {
      debugDefaultTargetPlatformOverride = platform;
      expect(
        service.isSupported,
        !kIsWeb && platform == TargetPlatform.android,
      );
    }
  });

  test(
    'reads the current icon and falls back for unknown or missing IDs',
    () async {
      for (final (reply, icon) in [
        for (final known in LauncherIcon.values) (known.name, known),
        ('unknown', LauncherIcon.classic),
        (null, LauncherIcon.classic),
      ]) {
        messenger.setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'current');
          expect(call.arguments, isNull);
          return reply;
        });
        expect(await service.current(), icon);
      }
    },
  );

  test(
    'sends the requested ID and returns the icon reported by Android',
    () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'apply');
        expect(call.arguments, 'sunset');
        return 'night';
      });

      expect(await service.apply(LauncherIcon.sunset), LauncherIcon.night);
    },
  );

  test('surfaces a failed switch', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'icon_change_failed');
    });

    await expectLater(
      service.apply(LauncherIcon.lens),
      throwsA(
        isA<PlatformException>().having(
          (error) => error.code,
          'code',
          'icon_change_failed',
        ),
      ),
    );
  });
}
