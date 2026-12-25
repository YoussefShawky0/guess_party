import 'package:flutter/material.dart';

import 'category_catalog.dart';

/// The table under the lamp with the chosen category as a big card.
class CategoryTableScene extends StatelessWidget {
  const CategoryTableScene({
    super.key,
    required this.status,
    required this.choices,
    required this.selected,
    required this.onSelected,
    required this.onShowAll,
    required this.onRetry,
    this.failureMessage,
    this.topInset = 0,
    this.enabled = true,
  });

  final CategoriesStatus status;

  /// From [categoryChoices]. Empty unless [status] is ready.
  final List<CategoryChoice> choices;

  /// Key of the chosen one, null for "Surprise us".
  final String? selected;
  final ValueChanged<String?> onSelected;
  final VoidCallback onShowAll;
  final VoidCallback onRetry;

  /// Why the list failed to load.
  final String? failureMessage;

  /// Height of the status bar, which the scene is drawn behind.
  final double topInset;
  final bool enabled;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
