import 'package:flutter/material.dart';

import 'category_catalog.dart';
import 'category_tile_grid.dart';
import 'setup_sheet.dart';

/// Lists every choice in a sheet and reports the pick, which may be "Surprise
/// us" (a null key). Closing the sheet without a pick reports nothing.
Future<void> showAllCategories(
  BuildContext context, {
  required List<CategoryChoice> choices,
  required String? selected,
  required ValueChanged<String?> onSelected,
}) async {
  final picked = await showSetupSheet<_Picked>(
    context,
    builder: (sheetContext) => CategoryTileGrid(
      key: const Key('all-categories-grid'),
      choices: choices,
      selected: selected,
      enabled: true,
      onSelected: (key) => Navigator.of(sheetContext).pop(_Picked(key)),
    ),
  );
  if (picked != null) onSelected(picked.key);
}

/// A sheet result that can be told apart from "dismissed" even when the
/// choice is "Surprise us" (a null key).
class _Picked {
  const _Picked(this.key);
  final String? key;
}
