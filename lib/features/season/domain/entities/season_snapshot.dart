import 'package:equatable/equatable.dart';
import 'package:guess_party/core/utils/cairo_time.dart';

enum SeasonStatus { upcoming, current, past }

enum SeasonItemKind { avatar, victory, legendary, frame }

class SeasonItem extends Equatable {
  const SeasonItem({
    required this.id,
    required this.kind,
    required this.lookId,
    required this.owned,
    this.price,
  });

  final String id;
  final SeasonItemKind kind;
  final String lookId;
  final bool owned;

  /// Null when the item is not sold: the legendary and the road prizes.
  final int? price;

  /// Sold for coins. The legendary needs all of these and the whole road.
  bool get isForSale => price != null;

  /// Wearable as a profile picture.
  bool get isAvatar =>
      kind == SeasonItemKind.avatar || kind == SeasonItemKind.legendary;

  @override
  List<Object?> get props => [id, kind, lookId, owned, price];
}

class Season extends Equatable {
  const Season({
    required this.id,
    required this.startsAt,
    required this.endsAt,
    required this.status,
    required this.steps,
    required this.completedAt,
    required this.items,
  });

  static const roadLength = 30;

  final String id;
  final DateTime startsAt;

  /// Exclusive.
  final DateTime endsAt;
  final SeasonStatus status;
  final int steps;
  final DateTime? completedAt;

  /// Empty while the season is upcoming.
  final List<SeasonItem> items;

  bool get isRoadFinished => steps >= roadLength;

  /// A road that can still move: it has started and is not finished.
  bool get isRoadOpen => status != SeasonStatus.upcoming && !isRoadFinished;

  SeasonItem? item(String id) {
    for (final item in items) {
      if (item.id == id) return item;
    }
    return null;
  }

  Iterable<SeasonItem> get itemsForSale => items.where((it) => it.isForSale);

  Iterable<SeasonItem> itemsOfKind(SeasonItemKind kind) =>
      items.where((it) => it.kind == kind);

  /// The Cairo day the season starts on.
  DateTime get startDay => CairoTime.day(startsAt);

  /// Whole days left, counting a started day. Never below zero.
  int daysLeft(DateTime serverNow) {
    final minutes = endsAt.difference(serverNow).inMinutes;
    return minutes <= 0 ? 0 : (minutes + 1439) ~/ 1440;
  }

  @override
  List<Object?> get props => [
    id,
    startsAt,
    endsAt,
    status,
    steps,
    completedAt,
    items,
  ];
}

/// A step of a road that paid something on the call that returned it.
class SeasonMilestone extends Equatable {
  const SeasonMilestone({required this.seasonId, required this.step});

  final String seasonId;
  final int step;

  @override
  List<Object?> get props => [seasonId, step];
}

/// Everything one call earned: coins without purchases, steps and milestones.
class SeasonDelta extends Equatable {
  const SeasonDelta({
    this.coins = 0,
    this.steps = 0,
    this.milestones = const [],
  });

  final int coins;
  final int steps;
  final List<SeasonMilestone> milestones;

  @override
  List<Object?> get props => [coins, steps, milestones];
}

class SeasonSnapshot extends Equatable {
  const SeasonSnapshot({
    required this.serverNow,
    required this.coins,
    required this.roadSeasonId,
    required this.nameColor,
    required this.victoryId,
    required this.extras,
    required this.delta,
    required this.seasons,
  });

  final DateTime serverNow;
  final int coins;

  /// The road the next step would move, or null when none can move.
  final String? roadSeasonId;

  /// Kept for a later screen: nothing draws them yet.
  final String? nameColor;
  final String? victoryId;
  final List<String> extras;
  final SeasonDelta delta;
  final List<Season> seasons;

  Season? season(String? id) {
    for (final season in seasons) {
      if (season.id == id) return season;
    }
    return null;
  }

  /// The season the pages talk about: the one running, otherwise the next
  /// one, otherwise the newest that ended.
  Season? get headline {
    Season? newest(SeasonStatus status) {
      Season? best;
      for (final season in seasons) {
        if (season.status != status) continue;
        if (best == null || season.endsAt.isAfter(best.endsAt)) best = season;
      }
      return best;
    }

    return newest(SeasonStatus.current) ??
        newest(SeasonStatus.upcoming) ??
        newest(SeasonStatus.past);
  }

  /// The road the road page draws.
  Season? get road => season(roadSeasonId) ?? headline;

  /// Roads the player may choose to move.
  List<Season> get openRoads => [
    for (final season in seasons)
      if (season.isRoadOpen) season,
  ];

  /// Whether the player owns [avatarId] through a season.
  bool ownsAvatar(String avatarId) => seasons.any(
    (season) => season.items.any(
      (item) => item.isAvatar && item.owned && item.lookId == avatarId,
    ),
  );

  /// Whether this answer lists the avatar [avatarId] and says it is not
  /// owned. An avatar the answer does not mention at all is not "lacking": the
  /// season may only be one this build cannot read.
  bool lacksAvatar(String avatarId) {
    final listed = [
      for (final season in seasons)
        for (final item in season.items)
          if (item.isAvatar && item.lookId == avatarId) item,
    ];
    return listed.isNotEmpty && listed.every((item) => !item.owned);
  }

  /// Owned season avatars, in the order of the server.
  List<String> get ownedAvatarIds => [
    for (final season in seasons)
      for (final item in season.items)
        if (item.isAvatar && item.owned) item.lookId,
  ];

  /// Whether the Royal frame (or any frame of a season) is owned.
  bool ownsFrame(String lookId) => seasons.any(
    (season) => season.items.any(
      (item) =>
          item.kind == SeasonItemKind.frame &&
          item.owned &&
          item.lookId == lookId,
    ),
  );

  @override
  List<Object?> get props => [
    serverNow,
    coins,
    roadSeasonId,
    nameColor,
    victoryId,
    extras,
    delta,
    seasons,
  ];
}
