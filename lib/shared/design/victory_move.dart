/// The victory dance a player brings to the final leaderboard
/// (`players.victory_id`). The name is the id that gets stored.
enum VictoryMove {
  none,
  pyramid;

  /// Null, or an id this build does not know, becomes [none].
  static VictoryMove fromId(String? id) =>
      values.firstWhere((move) => move.name == id, orElse: () => none);
}
