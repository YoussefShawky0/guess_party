import 'package:guess_party/features/season/data/models/season_snapshot_model.dart';
import 'package:guess_party/features/season/domain/entities/season_album.dart';
import 'package:guess_party/features/season/domain/season_catalog.dart';

/// A friend's album: the same tolerance as the snapshot, and no price.
class SeasonAlbumModel extends SeasonAlbum {
  const SeasonAlbumModel._(super.seasons);

  factory SeasonAlbumModel.fromJson(Map<String, dynamic> json) {
    final seasons = <AlbumSeason>[];
    for (final row in json['seasons'] as List) {
      final map = row as Map<String, dynamic>;
      final id = map['id'] as String;
      if (!SeasonCatalog.knowsSeason(id)) continue;
      final completed = map['completed_at'] as String?;
      seasons.add(
        AlbumSeason(
          id: id,
          completedAt: completed == null
              ? null
              : DateTime.parse(completed).toUtc(),
          items: SeasonSnapshotModel.items(id, map['items'] as List),
        ),
      );
    }
    return SeasonAlbumModel._(List.unmodifiable(seasons));
  }
}
