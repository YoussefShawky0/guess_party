import 'dart:convert';

import 'package:guess_party/core/data/google_avatar_trial_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SharedPrefsAvatarTrialStorage implements AvatarTrialStorage {
  SharedPrefsAvatarTrialStorage({SharedPreferences? preferences})
    : _preferences = preferences;

  SharedPreferences? _preferences;

  static String _key(String userId) => 'avatar_trial_v1.$userId';

  @override
  Future<AvatarTrialSnapshot> load(String userId) async {
    const empty = AvatarTrialSnapshot(ready: true);
    try {
      final prefs = _preferences ??= await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(userId));
      if (raw == null) return empty;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final tried = (data['tried'] as List<dynamic>).cast<String>().toSet();
      if (tried.any((id) => StoreSnapshot.productForAvatar(id) == null)) {
        return empty;
      }
      final active = data['active'] as Map<String, dynamic>?;
      final AvatarTrial? trial;
      if (active == null) {
        trial = null;
      } else {
        final avatarId = active['avatarId'] as String;
        if (!tried.contains(avatarId)) return empty;
        trial = AvatarTrial(
          avatarId: avatarId,
          expiresAt: DateTime.parse(active['expiresAt'] as String).toUtc(),
        );
      }
      return AvatarTrialSnapshot(
        ready: true,
        active: trial,
        tried: Set.unmodifiable(tried),
      );
    } catch (_) {
      return empty;
    }
  }

  @override
  Future<void> save(String userId, AvatarTrialSnapshot snapshot) async {
    final prefs = _preferences ??= await SharedPreferences.getInstance();
    final active = snapshot.active;
    final saved = await prefs.setString(
      _key(userId),
      jsonEncode({
        'active': active == null
            ? null
            : {
                'avatarId': active.avatarId,
                'expiresAt': active.expiresAt.toUtc().toIso8601String(),
              },
        'tried': snapshot.tried.toList(),
      }),
    );
    if (!saved) throw StateError('Avatar trial could not be saved');
  }
}
