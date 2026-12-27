import 'package:equatable/equatable.dart';
import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/season_catalog.dart';

/// One started season of an album. Items carry no price.
class AlbumSeason extends Equatable {
  const AlbumSeason({
    required this.id,
    required this.completedAt,
    required this.items,
  });

  final String id;
  final DateTime? completedAt;
  final List<SeasonItem> items;

  /// Everything the season gives to collect is owned, the legendary too. This
  /// is read from the items, not from [completedAt]: the plan does not say
  /// what completes a season for the server.
  bool get isComplete {
    final collectable = [
      for (final itemId in SeasonCatalog.itemIds(id))
        if (SeasonCatalog.kindOf(id, itemId) != SeasonItemKind.frame) itemId,
    ];
    return collectable.isNotEmpty &&
        collectable.every((itemId) => item(itemId)?.owned ?? false);
  }

  SeasonItem? item(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  @override
  List<Object?> get props => [id, completedAt, items];
}

class SeasonAlbum extends Equatable {
  const SeasonAlbum(this.seasons);

  /// The album of the account itself, from its own snapshot. Seasons that have
  /// not started have nothing to show.
  factory SeasonAlbum.of(SeasonSnapshot snapshot) => SeasonAlbum([
    for (final season in snapshot.seasons)
      if (season.status != SeasonStatus.upcoming)
        AlbumSeason(
          id: season.id,
          completedAt: season.completedAt,
          items: season.items,
        ),
  ]);

  final List<AlbumSeason> seasons;

  @override
  List<Object?> get props => [seasons];
}
