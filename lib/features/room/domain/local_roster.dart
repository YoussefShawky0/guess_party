/// Why one entered name cannot be used. Mirrors the server rules.
enum LocalNameIssue { tooShort, tooLong, duplicate }

class LocalRosterCheck {
  const LocalRosterCheck({required this.issues, required this.missingPlayers});

  /// One entry per row; null for a good or a blank row.
  final List<LocalNameIssue?> issues;

  /// How many more names are needed to reach the minimum.
  final int missingPlayers;

  bool get isReady => missingPlayers == 0 && issues.every((i) => i == null);
}

LocalRosterCheck checkLocalRoster(List<String> names) =>
    throw UnimplementedError();
