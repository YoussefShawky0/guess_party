import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';

/// The seasons this build has art and words for. The server may know more;
/// anything not listed here is left out when an answer is read, so an old app
/// never shows a season it cannot draw.
///
/// A new season also needs its own frame: the pages, the album and the step 20
/// celebration draw the Royal frame of the pharaohs by name.
abstract final class SeasonCatalog {
  static const pharaohs = 'pharaohs';

  /// Season id -> item id -> the kind that item must have.
  static const _items = <String, Map<String, SeasonItemKind>>{
    pharaohs: {
      'mummy': SeasonItemKind.avatar,
      'hippo': SeasonItemKind.avatar,
      'croc': SeasonItemKind.avatar,
      'pyramid': SeasonItemKind.victory,
      'cat': SeasonItemKind.legendary,
      'royal': SeasonItemKind.frame,
    },
  };

  /// Name colours and victory moves that can be kept. Nothing draws them yet.
  static const extras = {'gold'};
  static const victoryMoves = {'pyramid'};

  static bool knowsSeason(String id) => _items.containsKey(id);

  static bool knowsItem(String seasonId, String itemId, SeasonItemKind kind) =>
      _items[seasonId]?[itemId] == kind;

  static SeasonItemKind? kindOf(String seasonId, String itemId) =>
      _items[seasonId]?[itemId];

  /// The items of [seasonId] in the order the pages show them.
  static List<String> itemIds(String seasonId) =>
      _items[seasonId]?.keys.toList() ?? const [];
}
