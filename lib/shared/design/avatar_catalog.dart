import 'package:guess_party/shared/design/player_avatar.dart';

/// The fixed set of illustrated avatars shipped in `assets/avatars/`.
/// Ids are what gets stored, never the asset path. The server accepts
/// a00..a99; ids must never be reused or change group.
abstract final class AvatarCatalog {
  /// Free for everyone. Defaults come only from here.
  static final List<String> freeIds = _range(1, 24);

  /// Paid pack 1: the game's own character in disguise.
  static final List<String> disguiseIds = _range(25, 36);

  /// Paid pack 2: animals.
  static final List<String> animalIds = _range(37, 48);

  static final List<String> allIds = List.unmodifiable([
    ...freeIds,
    ...disguiseIds,
    ...animalIds,
  ]);

  static List<String> _range(int from, int to) => List.unmodifiable([
    for (var i = from; i <= to; i++) 'a${i.toString().padLeft(2, '0')}',
  ]);

  static String assetFor(String id) => 'assets/avatars/$id.png';

  /// Can be shown. Says nothing about who may pick it.
  static bool isValid(String? id) => id != null && allIds.contains(id);

  static bool isFree(String id) => freeIds.contains(id);

  /// Stable pick from [seed], so someone who never chose still looks the same.
  static String defaultFor(String seed) =>
      freeIds[PlayerAvatar.stableHash(seed) % freeIds.length];

  /// [id] when it is a catalog id, otherwise the default for [seed].
  static String resolve(String? id, {required String seed}) =>
      isValid(id) ? id! : defaultFor(seed);
}
