import 'dart:ui' show Color;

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

  /// Earned, never sold and never offered in the picker yet. For now nobody
  /// owns them (see `StoreSnapshot.canUseAvatar`).
  static final List<String> rewardIds = _range(49, 49);

  /// Season avatars: bought with coins or earned on a season's road. Never
  /// free, never in a paid pack, never offered by the trial. Only the account
  /// that owns one may wear it, and only on its own picture.
  static final List<String> seasonIds = _range(50, 53);

  static final List<String> allIds = List.unmodifiable([
    ...freeIds,
    ...disguiseIds,
    ...animalIds,
    ...rewardIds,
    ...seasonIds,
  ]);

  static List<String> _range(int from, int to) => List.unmodifiable([
    for (var i = from; i <= to; i++) 'a${i.toString().padLeft(2, '0')}',
  ]);

  static String assetFor(String id) => 'assets/avatars/$id.png';

  /// Can be shown. Says nothing about who may pick it.
  static bool isValid(String? id) => id != null && allIds.contains(id);

  static bool isFree(String id) => freeIds.contains(id);

  static bool isSeason(String? id) => id != null && seasonIds.contains(id);

  /// Stable pick from [seed], so someone who never chose still looks the same.
  static String defaultFor(String seed) =>
      freeIds[PlayerAvatar.stableHash(seed) % freeIds.length];

  /// [id] when it is a catalog id, otherwise the default for [seed].
  static String resolve(String? id, {required String seed}) =>
      isValid(id) ? id! : defaultFor(seed);

  /// The solid colour behind the character in the PNG of [id]. A test checks
  /// it against the real pixels.
  static Color backgroundOf(String id) {
    final index = allIds.indexOf(id);
    if (index < 0) throw ArgumentError.value(id, 'id', 'not a catalog id');
    if (index < 24) {
      return Color(_freeBackgrounds[index % _freeBackgrounds.length]);
    }
    if (index < 48) return Color(_packBackgrounds[index - 24]);
    if (index < 49) return Color(_rewardBackgrounds[index - 48]);
    return Color(_seasonBackgrounds[index - 49]);
  }

  /// a01..a24 repeat these 8.
  static const _freeBackgrounds = <int>[
    0xFF3F72AF,
    0xFF4988C4,
    0xFF1D546D,
    0xFF22C55E,
    0xFFF59E0B,
    0xFF8B5CF6,
    0xFF14B8A6,
    0xFFF472B6,
  ];

  /// a25..a48.
  static const _packBackgrounds = <int>[
    0xFF1D556D,
    0xFFF59E0B,
    0xFF14B8A6,
    0xFF8B5CF6,
    0xFF334E8A,
    0xFF1E293B,
    0xFFF472B6,
    0xFF22C55E,
    0xFF7C3AED,
    0xFFB91C1C,
    0xFF38BDF8,
    0xFF0E7490,
    0xFF8B5CF6,
    0xFF14B8A6,
    0xFF22C55E,
    0xFFF59E0B,
    0xFFF472B6,
    0xFF4A88C7,
    0xFF1D556D,
    0xFFFB7185,
    0xFF38BDF8,
    0xFF34D399,
    0xFF3B5BDB,
    0xFFFBBF24,
  ];

  /// a49.
  static const _rewardBackgrounds = <int>[0xFF312E81];

  /// a50..a53: mummy, hippo, crocodile, cat.
  static const _seasonBackgrounds = <int>[
    0xFFB4431A,
    0xFFF59E0B,
    0xFF312E81,
    0xFF4C2A86,
  ];
}
