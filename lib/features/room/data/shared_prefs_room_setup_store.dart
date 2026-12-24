import 'dart:convert';

import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsRoomSetupStore implements RoomSetupStore {
  const SharedPrefsRoomSetupStore();

  static const _version = 1;

  // All instances share the preferences cache. Queue the whole read/modify/write.
  static Future<void> _pendingWrite = Future<void>.value();

  static String setupKey(String userId) => 'room.setup.$userId';

  @override
  Future<SavedRoomSetup> load(String userId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return _read(prefs, userId);
    } catch (_) {
      return const SavedRoomSetup();
    }
  }

  @override
  Future<void> saveCreated(
    String userId, {
    required String mode,
    required RoomSettings settings,
    required String playedCategory,
    LocalGroup? group,
  }) {
    if (_validMode(mode) == null) return Future<void>.value();
    return _update(
      userId,
      (previous) => SavedRoomSetup(
        lastMode: mode,
        online: mode == GameConstants.gameModeOnline
            ? settings
            : previous.online,
        local: mode == GameConstants.gameModeLocal ? settings : previous.local,
        group: group ?? previous.group,
        lastCategory: playedCategory,
      ),
    );
  }

  @override
  Future<void> forgetGroup(String userId) => _update(
    userId,
    (previous) => SavedRoomSetup(
      lastMode: previous.lastMode,
      online: previous.online,
      local: previous.local,
      lastCategory: previous.lastCategory,
    ),
  );

  Future<void> _update(
    String userId,
    SavedRoomSetup Function(SavedRoomSetup) update,
  ) {
    _pendingWrite = _pendingWrite.then((_) async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final next = update(_read(prefs, userId));
        final encoded = jsonEncode({
          'version': _version,
          'lastMode': next.lastMode,
          'online': _encodeSettings(next.online),
          'local': _encodeSettings(next.local),
          if (next.group case final group?)
            'group': {'names': group.names, 'avatarIds': group.avatarIds},
          'lastCategory': next.lastCategory,
        });
        var saved = false;
        try {
          saved = await prefs.setString(setupKey(userId), encoded);
        } finally {
          // SharedPreferences updates its cache before the platform write.
          if (!saved) await prefs.reload();
        }
      } catch (_) {
        // Remembering the form is optional. Keep the write queue usable.
      }
    });
    return _pendingWrite;
  }

  static SavedRoomSetup _read(SharedPreferences prefs, String userId) {
    final raw = prefs.get(setupKey(userId));
    if (raw is! String) return const SavedRoomSetup();

    final Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return const SavedRoomSetup();
    }
    if (json is! Map<String, dynamic> || json['version'] != _version) {
      return const SavedRoomSetup();
    }
    return SavedRoomSetup(
      lastMode: _validMode(json['lastMode']),
      online: _decodeSettings(json['online']),
      local: _decodeSettings(json['local']),
      group: _decodeGroup(json['group']),
      lastCategory: _readString(json['lastCategory']),
    );
  }

  static String? _validMode(Object? mode) => switch (mode) {
    GameConstants.gameModeOnline => GameConstants.gameModeOnline,
    GameConstants.gameModeLocal => GameConstants.gameModeLocal,
    _ => null,
  };

  static String? _readString(Object? value) => value is String ? value : null;

  static RoomSettings? _decodeSettings(Object? json) {
    if (json is! Map<String, dynamic>) return null;

    const defaults = RoomSettings();
    final rounds = json['rounds'];
    final maxPlayers = json['maxPlayers'];
    final hintSeconds = json['hintSeconds'];
    return RoomSettings(
      category: _readString(json['category']),
      rounds: rounds is int
          ? rounds.clamp(RoomSetupLimits.minRounds, RoomSetupLimits.maxRounds)
          : defaults.rounds,
      hintSeconds:
          hintSeconds is int &&
              RoomSetupLimits.hintSecondsOptions.contains(hintSeconds)
          ? hintSeconds
          : defaults.hintSeconds,
      maxPlayers: maxPlayers is int
          ? maxPlayers.clamp(
              RoomSetupLimits.minPlayers,
              RoomSetupLimits.maxPlayers,
            )
          : defaults.maxPlayers,
    );
  }

  static Map<String, Object?>? _encodeSettings(RoomSettings? settings) {
    if (settings == null) return null;
    return {
      'category': settings.category,
      'rounds': settings.rounds,
      'hintSeconds': settings.hintSeconds,
      'maxPlayers': settings.maxPlayers,
    };
  }

  static LocalGroup? _decodeGroup(Object? json) {
    if (json is! Map<String, dynamic>) return null;

    final rows = json['names'];
    if (rows is! List ||
        rows.length < RoomSetupLimits.minPlayers ||
        rows.length > RoomSetupLimits.maxPlayers) {
      return null;
    }

    final names = <String>[];
    for (final row in rows) {
      if (row is! String || row.trim().isEmpty) return null;
      names.add(row.trim());
    }
    if (!checkLocalRoster(names).isReady) return null;

    final avatars = json['avatarIds'];
    return LocalGroup(
      names: List.unmodifiable(names),
      avatarIds: List.unmodifiable([
        for (var index = 0; index < names.length; index++)
          _decodeAvatar(
            avatars is List && index < avatars.length ? avatars[index] : null,
          ),
      ]),
    );
  }

  static String? _decodeAvatar(Object? value) {
    final id = _readString(value);
    return AvatarCatalog.isValid(id) ? id : null;
  }
}
