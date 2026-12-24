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

LocalRosterCheck checkLocalRoster(List<String> names) {
  final seen = <String>{};
  final issues = <LocalNameIssue?>[];
  var playerCount = 0;

  for (final row in names) {
    final name = row.trim();
    if (name.isEmpty) {
      issues.add(null);
      continue;
    }

    playerCount++;
    if (!seen.add(name.toLowerCase())) {
      issues.add(LocalNameIssue.duplicate);
      continue;
    }

    final length = name.runes.length;
    issues.add(switch (length) {
      < 2 => LocalNameIssue.tooShort,
      > 20 => LocalNameIssue.tooLong,
      _ => null,
    });
  }

  return LocalRosterCheck(
    issues: issues,
    missingPlayers: (4 - playerCount).clamp(0, 4),
  );
}
