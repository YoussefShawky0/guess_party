import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/features/room/data/shared_prefs_room_setup_store.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _user = 'user-a';
const _otherUser = 'user-b';
const _online = GameConstants.gameModeOnline;
const _local = GameConstants.gameModeLocal;
const _onlineSettings = RoomSettings(category: 'animals', maxPlayers: 6);
const _localSettings = RoomSettings(rounds: 7, hintSeconds: 600);
const _names = ['أحمد', 'مريم', 'نور', 'علي'];
const _group = LocalGroup(names: _names, avatarIds: ['a01', null, 'a25', null]);

void main() {
  final store = SharedPrefsRoomSetupStore();
  final key = SharedPrefsRoomSetupStore.setupKey(_user);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'mode settings, played category and group survive a new instance',
    () async {
      await store.saveCreated(
        _user,
        mode: _local,
        settings: _localSettings,
        playedCategory: 'food',
        group: _group,
      );
      await store.saveCreated(
        _user,
        mode: _online,
        settings: _onlineSettings,
        playedCategory: 'animals',
      );
      await (await SharedPreferences.getInstance()).reload();

      expect(
        await SharedPrefsRoomSetupStore().load(_user),
        const SavedRoomSetup(
          lastMode: _online,
          online: _onlineSettings,
          local: _localSettings,
          group: _group,
          lastCategory: 'animals',
        ),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getKeys(), {key});
      expect((jsonDecode(prefs.getString(key)!) as Map)['version'], 1);
    },
  );

  test(
    'settings for the same mode and a supplied group replace previous values',
    () async {
      const replacement = LocalGroup(
        names: ['حسن', 'عمر', 'سارة', 'ريم'],
        avatarIds: [null, null, null, 'a48'],
      );

      await store.saveCreated(
        _user,
        mode: _local,
        settings: _localSettings,
        playedCategory: 'food',
        group: _group,
      );
      await store.saveCreated(
        _user,
        mode: _local,
        settings: const RoomSettings(category: 'sports'),
        playedCategory: 'sports',
        group: replacement,
      );

      expect(
        await store.load(_user),
        const SavedRoomSetup(
          lastMode: _local,
          local: RoomSettings(category: 'sports'),
          group: replacement,
          lastCategory: 'sports',
        ),
      );
    },
  );

  test('users are isolated and forgetting removes only the group', () async {
    expect(await store.load(_user), const SavedRoomSetup());
    await store.saveCreated(
      _user,
      mode: _online,
      settings: _onlineSettings,
      playedCategory: 'animals',
    );
    for (final user in [_user, _otherUser]) {
      await store.saveCreated(
        user,
        mode: _local,
        settings: _localSettings,
        playedCategory: 'food',
        group: _group,
      );
    }

    await store.forgetGroup(_user);

    expect(
      await store.load(_user),
      const SavedRoomSetup(
        lastMode: _local,
        online: _onlineSettings,
        local: _localSettings,
        lastCategory: 'food',
      ),
    );
    expect(
      await store.load(_otherUser),
      const SavedRoomSetup(
        lastMode: _local,
        local: _localSettings,
        group: _group,
        lastCategory: 'food',
      ),
    );
  });

  test(
    'malformed, non-object, unversioned and old values load empty',
    () async {
      for (final raw in [
        42,
        '{',
        '[]',
        '{"lastMode":"local"}',
        '{"version":0,"lastMode":"local"}',
        '{"version":2,"lastMode":"local"}',
      ]) {
        SharedPreferences.setMockInitialValues({key: raw});
        expect(await store.load(_user), const SavedRoomSetup(), reason: '$raw');
      }

      SharedPreferences.setMockInitialValues({key: '{'});
      await store.saveCreated(
        _user,
        mode: _online,
        settings: _onlineSettings,
        playedCategory: 'animals',
      );
      expect((await store.load(_user)).online, _onlineSettings);
    },
  );

  test('clamps settings and recovers malformed fields independently', () async {
    SharedPreferences.setMockInitialValues({
      key: jsonEncode({
        'version': 1,
        'lastMode': 'unknown',
        'lastCategory': 123,
        'online': {
          'category': 'animals',
          'rounds': -5,
          'hintSeconds': 301,
          'maxPlayers': 20,
        },
        'local': {
          'category': false,
          'rounds': 50,
          'hintSeconds': 900,
          'maxPlayers': -8,
        },
      }),
    });

    expect(
      await store.load(_user),
      const SavedRoomSetup(
        online: RoomSettings(category: 'animals', rounds: 3),
        local: RoomSettings(rounds: 10, hintSeconds: 900, maxPlayers: 4),
      ),
    );

    SharedPreferences.setMockInitialValues({
      key: jsonEncode({
        'version': 1,
        'lastMode': _online,
        'lastCategory': 'food',
        'online': {'rounds': '4', 'hintSeconds': '420', 'maxPlayers': 6.5},
        'local': [],
      }),
    });

    expect(
      await store.load(_user),
      const SavedRoomSetup(
        lastMode: _online,
        online: RoomSettings(),
        lastCategory: 'food',
      ),
    );
  });

  test('every supported hint duration round-trips', () async {
    for (final seconds in RoomSetupLimits.hintSecondsOptions) {
      await store.saveCreated(
        _user,
        mode: _local,
        settings: RoomSettings(hintSeconds: seconds),
        playedCategory: 'food',
      );
      expect((await store.load(_user)).local?.hintSeconds, seconds);
    }
  });

  test('rejects invalid rosters while retaining other fields', () async {
    for (final names in [
      ['أحمد', 'مريم', 'نور'],
      List.generate(11, (index) => 'لاعب $index'),
      [..._names, ' '],
      [..._names, ' أحمد '],
      [..._names, '😀'],
      [..._names, '😀' * 21],
      [..._names, 42],
    ]) {
      SharedPreferences.setMockInitialValues({
        key: jsonEncode({
          'version': 1,
          'lastCategory': 'food',
          'group': {'names': names},
        }),
      });
      expect(
        await store.load(_user),
        const SavedRoomSetup(lastCategory: 'food'),
        reason: '$names',
      );
    }
  });

  test('trims names and aligns avatar IDs with the loaded roster', () async {
    final names = [..._names, '😀😀', ' سالم ', 'ليلى', 'سارة', 'حسن', 'عمر'];
    for (final (raw, expected) in [
      (['a48', 'a00', 12], ['a48', null, null]),
      (List.filled(11, 'a01'), List.filled(10, 'a01')),
      ('a01', <String?>[]),
      (null, <String?>[]),
    ]) {
      SharedPreferences.setMockInitialValues({
        key: jsonEncode({
          'version': 1,
          'group': {'names': names, 'avatarIds': raw},
        }),
      });
      final setup = await store.load(_user);
      expect(setup.group?.names, names.map((name) => name.trim()));
      expect(setup.group?.avatarIds, [
        ...expected,
        ...List.filled(10 - expected.length, null),
      ]);
    }
  });

  test(
    'overlapping saves and forget retain changes in invocation order',
    () async {
      final secondStore = SharedPrefsRoomSetupStore();
      await Future.wait([
        store.saveCreated(
          _user,
          mode: _local,
          settings: _localSettings,
          playedCategory: 'food',
          group: _group,
        ),
        secondStore.saveCreated(
          _user,
          mode: _online,
          settings: _onlineSettings,
          playedCategory: 'animals',
        ),
        store.forgetGroup(_user),
        secondStore.saveCreated(
          _user,
          mode: _local,
          settings: const RoomSettings(rounds: 9),
          playedCategory: 'sports',
        ),
      ]);
      await (await SharedPreferences.getInstance()).reload();

      expect(
        await secondStore.load(_user),
        const SavedRoomSetup(
          lastMode: _local,
          online: _onlineSettings,
          local: RoomSettings(rounds: 9),
          lastCategory: 'sports',
        ),
      );
    },
  );
}
