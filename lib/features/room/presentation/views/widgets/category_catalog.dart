import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Where the category list is.
enum CategoriesStatus { loading, ready, failed, empty }

/// One thing the player can pick on the category card.
class CategoryChoice {
  const CategoryChoice({
    required this.key,
    required this.picture,
    required this.label,
  });

  /// Null is "Surprise us".
  final String? key;

  /// Asset of its drawing.
  final String picture;
  final String label;
}

/// "Surprise us", then the favourites, then the rest in server order. The
/// card, the strip and the full list all walk this one list.
List<CategoryChoice> categoryChoices(
  AppLocalizations l10n,
  Map<String, RoomCategory> categories,
) {
  final keys = {
    ..._preferredCategories.where(categories.containsKey),
    ...categories.keys,
  };
  return [
    CategoryChoice(
      key: null,
      picture: surprisePicture,
      label: l10n.createSurpriseUs,
    ),
    for (final key in keys)
      CategoryChoice(
        key: key,
        picture: categoryPicture(categories[key]!.icon),
        label: l10n.categoryName(key, categories[key]!.name),
      ),
  ];
}

const _pictures = {
  'surprise',
  'football_players',
  'animals',
  'foods',
  'places',
  'clothes',
  'islamic_figures',
  'daily_products',
  'professions',
  'sports',
  'transport',
  'fruits_vegetables',
  'countries',
};

/// The drawing of "Surprise us", which is not a category on the server.
final surprisePicture = categoryPicture('surprise');

/// The asset of a category drawing. [icon] comes from the server and may be
/// newer than this app: an unknown one gets the general drawing. Never the
/// only carrier of meaning, every picture has a text label.
String categoryPicture(String icon) =>
    'assets/icons/category/${_pictures.contains(icon) ? icon : 'other'}.png';

/// The categories offered first, in this order.
const _preferredCategories = [
  'football_players',
  'animals',
  'foods',
  'places',
  'clothes',
];
