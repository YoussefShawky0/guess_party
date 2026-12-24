/// Decorative emoji of a category. Never the only carrier of meaning: every
/// tile also has a text label.
const surpriseEmoji = '🎲';

String categoryEmoji(String key) => switch (key) {
  'football_players' => '⚽',
  'animals' => '🐾',
  'foods' => '🍔',
  'places' => '🗺️',
  'clothes' => '👕',
  'islamic_figures' => '🕌',
  'daily_products' => '🧴',
  'professions' => '👷',
  'sports' => '🏅',
  'transport' => '🚌',
  'fruits_vegetables' => '🍉',
  'countries' => '🌍',
  _ => '🎯',
};

/// The categories offered first, in this order.
const _preferredCategories = [
  'football_players',
  'animals',
  'foods',
  'places',
  'clothes',
];

/// How many category tiles sit next to "Surprise us" on the form.
const visibleCategoryCount = 5;

/// The category keys shown on the form itself. Categories the server does not
/// have are skipped and the gaps are filled in server order. A [selected]
/// category that would be hidden takes the last tile.
List<String> visibleCategoryKeys(
  Iterable<String> serverKeys, {
  String? selected,
}) {
  final available = serverKeys.toList();
  final shown = <String>[
    for (final key in _preferredCategories)
      if (available.contains(key)) key,
  ];
  for (final key in available) {
    if (shown.length >= visibleCategoryCount) break;
    if (!shown.contains(key)) shown.add(key);
  }
  final visible = shown.take(visibleCategoryCount).toList();
  if (selected != null &&
      available.contains(selected) &&
      !visible.contains(selected)) {
    visible[visible.length - 1] = selected;
  }
  return visible;
}
