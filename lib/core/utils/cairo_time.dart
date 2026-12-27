/// Africa/Cairo, which the server uses for every day of the game. The phone's
/// own date and zone are never used: they can be wrong or somewhere else.
///
/// Egypt is UTC+2, and UTC+3 from the last Friday of April to the last
/// Thursday of October (since 2023).
abstract final class CairoTime {
  static Duration offsetAt(DateTime instant) {
    final utc = instant.toUtc();
    final start = _last(
      utc.year,
      DateTime.april,
      DateTime.friday,
    ).subtract(const Duration(hours: 2));
    // The night between Thursday and Friday ends at 24:00 summer time.
    final end = _last(
      utc.year,
      DateTime.october,
      DateTime.thursday,
    ).add(const Duration(hours: 21));
    final summer = !utc.isBefore(start) && utc.isBefore(end);
    return Duration(hours: summer ? 3 : 2);
  }

  /// The Cairo calendar day of [instant], as a UTC midnight.
  static DateTime day(DateTime instant) {
    final wall = instant.toUtc().add(offsetAt(instant));
    return DateTime.utc(wall.year, wall.month, wall.day);
  }

  static DateTime _last(int year, int month, int weekday) {
    var day = DateTime.utc(year, month + 1, 0);
    while (day.weekday != weekday) {
      day = day.subtract(const Duration(days: 1));
    }
    return day;
  }
}
