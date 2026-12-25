import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_catalog.dart';

void main() {
  group('categoryChoices', () {
    const server = {
      'places': RoomCategory(key: 'places', name: 'Places', icon: 'places'),
      'sports': RoomCategory(key: 'sports', name: 'Sports', icon: 'sports'),
      'animals': RoomCategory(key: 'animals', name: 'Animals', icon: 'animals'),
      'new_one': RoomCategory(key: 'new_one', name: 'New', icon: 'brand_new'),
    };

    test('Surprise us first, then the favourites, then server order', () {
      final choices = categoryChoices(AppLocalizationsEn(), server);
      expect(choices.map((c) => c.key), [
        null,
        'animals',
        'places',
        'sports',
        'new_one',
      ]);
      expect(choices.first.label, 'Surprise us');
      expect(choices.first.picture, surprisePicture);
      expect(choices[1].label, 'Animals');
    });

    test('an icon the app does not know gets the general drawing', () {
      final choices = categoryChoices(AppLocalizationsEn(), server);
      expect(choices.last.picture, 'assets/icons/category/other.png');
    });

    test('no categories leave only Surprise us', () {
      final choices = categoryChoices(AppLocalizationsEn(), const {});
      expect(choices.map((c) => c.key), [null]);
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
