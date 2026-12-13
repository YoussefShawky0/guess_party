import 'package:guess_party/shared/design/player_avatar.dart';

/// The fixed set of illustrated avatars shipped in `assets/avatars/`.
/// Ids ('a01'..'a24') are what gets stored, never the asset path.
abstract final class AvatarCatalog {
  static const int count = 24;

  static final List<String> ids = List<String>.unmodifiable(
    List<String>.generate(
      count,
      (i) => 'a${(i + 1).toString().padLeft(2, '0')}',
    ),
  );

  static String assetFor(String id) => 'assets/avatars/$id.png';

  static bool isValid(String? id) => id != null && ids.contains(id);

  /// Stable pick from [seed], so someone who never chose still looks the same.
  static String defaultFor(String seed) =>
      ids[PlayerAvatar.stableHash(seed) % ids.length];

  /// [id] when it is a catalog id, otherwise the default for [seed].
  static String resolve(String? id, {required String seed}) =>
      isValid(id) ? id! : defaultFor(seed);
}
