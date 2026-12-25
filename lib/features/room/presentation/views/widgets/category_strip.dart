import 'package:flutter/material.dart';

import 'category_catalog.dart';

/// Every category as a small picture in one sideways row.
class CategoryStrip extends StatelessWidget {
  const CategoryStrip({
    super.key,
    required this.status,
    required this.choices,
    required this.selected,
    required this.onSelected,
    this.enabled = true,
  });

  final CategoriesStatus status;
  final List<CategoryChoice> choices;
  final String? selected;
  final ValueChanged<String?> onSelected;
  final bool enabled;

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
