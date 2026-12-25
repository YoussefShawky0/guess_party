/// Who the stats belong to: shown on the blue stage of the stats page.
class StatsPlayer {
  const StatsPlayer({required this.name, this.avatarId, this.id});

  final String name;

  /// Catalog id saved on the account. Unknown or null: the default face for
  /// [id] is shown.
  final String? avatarId;

  /// Seeds the default face, so it matches the one on the Me page.
  final String? id;
}
