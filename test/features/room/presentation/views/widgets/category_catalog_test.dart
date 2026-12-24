import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_catalog.dart';

void main() {
  group('visibleCategoryKeys', () {
    const all = [
      'places',
      'animals',
      'football_players',
      'islamic_figures',
      'foods',
      'clothes',
      'sports',
    ];

    test('puts the favourites first, in their own order', () {
      expect(visibleCategoryKeys(all), [
        'football_players',
        'animals',
        'foods',
        'places',
        'clothes',
      ]);
    });

    test('skips what the server lacks and fills in server order', () {
      expect(
        visibleCategoryKeys(['sports', 'animals', 'transport', 'foods', 'x']),
        ['animals', 'foods', 'sports', 'transport', 'x'],
      );
    });

    test('shows fewer tiles when the server has fewer categories', () {
      expect(visibleCategoryKeys(['animals', 'x']), ['animals', 'x']);
      expect(visibleCategoryKeys(const []), isEmpty);
    });

    test('a hidden selection takes the last tile', () {
      expect(visibleCategoryKeys(all, selected: 'islamic_figures'), [
        'football_players',
        'animals',
        'foods',
        'places',
        'islamic_figures',
      ]);
    });

    test('a visible or unknown selection changes nothing', () {
      final plain = visibleCategoryKeys(all);
      expect(visibleCategoryKeys(all, selected: 'animals'), plain);
      expect(visibleCategoryKeys(all, selected: 'gone'), plain);
    });
  });

  test('every known category has its emoji, others a fallback', () {
    const expected = {
      'football_players': '⚽',
      'animals': '🐾',
      'foods': '🍔',
      'places': '🗺️',
      'clothes': '👕',
      'islamic_figures': '🕌',
      'daily_products': '🧴',
      'professions': '👷',
      'sports': '🏅',
      'transport': '🚌',
      'fruits_vegetables': '🍉',
      'countries': '🌍',
      'other': '🎯',
      'brand_new': '🎯',
    };
    expected.forEach((key, emoji) => expect(categoryEmoji(key), emoji));
    expect(surpriseEmoji, '🎲');
  });
}
