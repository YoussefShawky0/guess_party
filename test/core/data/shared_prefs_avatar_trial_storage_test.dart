import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/data/shared_prefs_avatar_trial_storage.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a new storage instance restores each account independently', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = SharedPrefsAvatarTrialStorage();
    final snapshot = AvatarTrialSnapshot(
      ready: true,
      active: AvatarTrial(
        avatarId: 'a25',
        expiresAt: DateTime.utc(2026, 12, 24),
      ),
      tried: const {'a25', 'a39'},
    );
    await storage.save('first', snapshot);
    await storage.save(
      'guest',
      const AvatarTrialSnapshot(ready: true, tried: {'a41'}),
    );

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getKeys(), {'avatar_trial_v1.first', 'avatar_trial_v1.guest'});

    final reopened = SharedPrefsAvatarTrialStorage();
    expect(await reopened.load('first'), snapshot);
    expect(
      await reopened.load('guest'),
      const AvatarTrialSnapshot(ready: true, tried: {'a41'}),
    );
    expect(
      await reopened.load('other'),
      const AvatarTrialSnapshot(ready: true),
    );
  });

  test('corrupt records load as empty and can be replaced', () async {
    for (final corrupt in [
      'invalid JSON',
      42,
      '{"tried":[42]}',
      '{"tried":["a01"]}',
      '{"tried":["a25"],"active":{"avatarId":"a25","expiresAt":"yesterday"}}',
      '{"tried":[],"active":{"avatarId":"a25","expiresAt":"2026-12-24T00:00:00Z"}}',
    ]) {
      SharedPreferences.setMockInitialValues({
        'avatar_trial_v1.first': corrupt,
      });
      final storage = SharedPrefsAvatarTrialStorage();
      expect(
        await storage.load('first'),
        const AvatarTrialSnapshot(ready: true),
      );
      const replacement = AvatarTrialSnapshot(ready: true, tried: {'a25'});
      await storage.save('first', replacement);
      expect(await storage.load('first'), replacement);
    }
  });
}
