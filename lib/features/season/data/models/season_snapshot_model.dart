import 'package:guess_party/features/season/domain/entities/season_snapshot.dart';
import 'package:guess_party/features/season/domain/season_catalog.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';

/// Reads the answer of the season calls. A season, an item, a kind, a status
/// or an extra this build does not know is left out, never an error: the
/// server may be newer than the app.
class SeasonSnapshotModel extends SeasonSnapshot {
  const SeasonSnapshotModel._({
    required super.serverNow,
    required super.coins,
    required super.roadSeasonId,
    required super.nameColor,
    required super.victoryId,
    required super.extras,
    required super.delta,
    required super.seasons,
  });

  factory SeasonSnapshotModel.fromJson(Map<String, dynamic> json) {
    final nameColor = json['name_color'];
    final victory = json['victory_id'];
    return SeasonSnapshotModel._(
      serverNow: DateTime.parse(json['server_now'] as String).toUtc(),
      coins: json['coins'] as int,
      roadSeasonId: json['road_season_id'] as String?,
      nameColor: SeasonCatalog.extras.contains(nameColor)
          ? nameColor as String
          : null,
      victoryId: SeasonCatalog.victoryMoves.contains(victory)
          ? victory as String
          : null,
      extras: List.unmodifiable([
        for (final extra in json['extras'] as List? ?? const [])
          if (SeasonCatalog.extras.contains(extra)) extra as String,
      ]),
      delta: _delta(json['delta']),
      seasons: List.unmodifiable([
        for (final row in json['seasons'] as List)
          ?_season(row as Map<String, dynamic>),
      ]),
    );
  }

  static SeasonDelta _delta(Object? json) {
    if (json is! Map<String, dynamic>) return const SeasonDelta();
    return SeasonDelta(
      coins: json['coins'] as int? ?? 0,
      steps: json['steps'] as int? ?? 0,
      milestones: List.unmodifiable([
        for (final row in json['milestones'] as List? ?? const [])
          if (row case {'season_id': final String id, 'step': final int step})
            SeasonMilestone(seasonId: id, step: step),
      ]),
    );
  }

  static Season? _season(Map<String, dynamic> json) {
    final id = json['id'] as String;
    final status = SeasonStatus.values
        .where((it) => it.name == json['status'])
        .firstOrNull;
    if (!SeasonCatalog.knowsSeason(id) || status == null) return null;
    return Season(
      id: id,
      startsAt: DateTime.parse(json['starts_at'] as String).toUtc(),
      endsAt: DateTime.parse(json['ends_at'] as String).toUtc(),
      status: status,
      steps: json['steps'] as int,
      completedAt: _date(json['completed_at'] as String?),
      items: items(id, json['items'] as List),
    );
  }

  /// The known items of [seasonId]. Also used by the album.
  static List<SeasonItem> items(String seasonId, List<dynamic> rows) =>
      List.unmodifiable([
        for (final row in rows) ?_item(seasonId, row as Map<String, dynamic>),
      ]);

  static SeasonItem? _item(String seasonId, Map<String, dynamic> json) {
    final kind = SeasonItemKind.values
        .where((it) => it.name == json['kind'])
        .firstOrNull;
    final id = json['id'] as String;
    final look = json['look_id'] as String;
    if (kind == null ||
        !SeasonCatalog.knowsItem(seasonId, id, kind) ||
        !_knowsLook(kind, look)) {
      return null;
    }
    return SeasonItem(
      id: id,
      kind: kind,
      lookId: look,
      owned: json['owned'] as bool,
      price: json['price'] as int?,
    );
  }

  /// An item must point at art that exists, so that "owned" can never name an
  /// avatar the catalog does not hold as a season avatar.
  static bool _knowsLook(SeasonItemKind kind, String look) => switch (kind) {
    SeasonItemKind.avatar ||
    SeasonItemKind.legendary => AvatarCatalog.seasonIds.contains(look),
    SeasonItemKind.frame => FrameId.fromId(look) != FrameId.plain,
    SeasonItemKind.victory => SeasonCatalog.victoryMoves.contains(look),
  };

  static DateTime? _date(String? raw) =>
      raw == null ? null : DateTime.parse(raw).toUtc();
}
