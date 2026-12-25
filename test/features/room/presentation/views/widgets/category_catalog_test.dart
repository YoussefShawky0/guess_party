import 'dart:io';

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

  test('every drawing in the app can be named by the server', () {
    final files = Directory('assets/icons/category').listSync().toList();
    expect(files, hasLength(14));
    for (final file in files) {
      final name = file.uri.pathSegments.last.replaceAll('.png', '');
      expect(categoryPicture(name), 'assets/icons/category/$name.png');
    }
    expect(surprisePicture, 'assets/icons/category/surprise.png');
  });

  test('an unknown icon gets the general drawing, never its own path', () {
    for (final icon in ['brand_new', '', '../app_icon']) {
      expect(categoryPicture(icon), 'assets/icons/category/other.png');
    }
  });
}
