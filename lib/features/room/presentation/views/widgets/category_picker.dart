import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/room_query_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/shimmer.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'category_catalog.dart';
import 'category_tile_grid.dart';

export 'category_tile_grid.dart';

/// Where the category list is.
enum CategoriesStatus { loading, ready, failed, empty }

/// "What will you play?": "Surprise us" and the first categories as tiles,
/// the rest in a sheet. [selected] null is "Surprise us".
class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.status,
    required this.categories,
    required this.selected,
    required this.onSelected,
    required this.onRetry,
    this.failureMessage,
    this.enabled = true,
  });

  final CategoriesStatus status;

  /// By server key, in server order.
  final Map<String, RoomCategory> categories;
  final String? selected;
  final ValueChanged<String?> onSelected;
  final VoidCallback onRetry;

  /// Why the list failed to load (offline or something else).
  final String? failureMessage;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final ready = status == CategoriesStatus.ready;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // A Wrap, not a Row: at a large text size the link drops below the
        // question instead of squeezing it.
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              l10n.createCategoryQuestion,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                fontSize: 18,
                color: colors.textPrimary,
              ),
            ),
            if (ready || status == CategoriesStatus.loading)
              Opacity(
                opacity: ready ? 1 : 0,
                child: TextButton(
                  key: ready ? const Key('all-categories-button') : null,
                  onPressed: ready && enabled ? () => _openAll(context) : null,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    foregroundColor: colors.textMuted,
                    textStyle: Theme.of(
                      context,
                    ).textTheme.labelLarge!.copyWith(fontSize: 14),
                  ),
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Keep the wrap point independent of the catalog size.
                      Opacity(
                        opacity: 0,
                        child: Text(l10n.createAllCategories(999)),
                      ),
                      Positioned.fill(
                        child: Center(
                          child: Text(
                            l10n.createAllCategories(categories.length),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: tokens.spacing.sm),
        switch (status) {
          CategoriesStatus.loading => Shimmer(
            key: const Key('categories-loading'),
            label: l10n.createBlockedCategories,
            child: const CategoryLoadingGrid(),
          ),
          CategoriesStatus.ready => CategoryTileGrid(
            minimumTileCount: CategoryLoadingGrid.tileCount,
            tiles: _tiles(
              context,
              visibleCategoryKeys(categories.keys, selected: selected),
            ),
            selected: selected,
            enabled: enabled,
            onSelected: onSelected,
          ),
          CategoriesStatus.failed || CategoriesStatus.empty => _Problem(
            message: status == CategoriesStatus.empty
                ? l10n.createCategoriesEmpty
                : (failureMessage ?? l10n.categoriesLoadFailed),
            onRetry: enabled ? onRetry : null,
          ),
        },
      ],
    );
  }

  List<CategoryTileData> _tiles(BuildContext context, List<String> keys) {
    final l10n = context.l10n;
    return [
      CategoryTileData(
        key: null,
        picture: surprisePicture,
        label: l10n.createSurpriseUs,
      ),
      for (final key in keys)
        CategoryTileData(
          key: key,
          picture: categoryPicture(categories[key]!.icon),
          label: l10n.categoryName(key, categories[key]!.name),
        ),
    ];
  }

  Future<void> _openAll(BuildContext context) async {
    final tiles = _tiles(context, categories.keys.toList());
    final picked = await showModalBottomSheet<_Picked>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.of(context).background,
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: CategoryTileGrid(
                key: const Key('all-categories-grid'),
                tiles: tiles,
                selected: selected,
                enabled: true,
                onSelected: (key) =>
                    Navigator.of(sheetContext).pop(_Picked(key)),
              ),
            ),
          ),
        ),
      ),
    );
    if (picked != null) onSelected(picked.key);
  }
}

/// A sheet result that can be told apart from "dismissed" even when the
/// choice is "Surprise us" (a null key).
class _Picked {
  const _Picked(this.key);
  final String? key;
}

class _Problem extends StatelessWidget {
  const _Problem({required this.message, required this.onRetry});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Container(
      key: const Key('categories-problem'),
      padding: EdgeInsets.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
      ),
      child: Column(
        children: [
          Text(
            message,
            textAlign: TextAlign.center,
            style: softText(context, size: 15, color: colors.textPrimary),
          ),
          SizedBox(height: tokens.spacing.sm),
          TextButton(
            key: const Key('categories-retry'),
            onPressed: onRetry,
            style: TextButton.styleFrom(
              minimumSize: const Size(48, 48),
              textStyle: Theme.of(
                context,
              ).textTheme.labelLarge!.copyWith(fontSize: 15),
            ),
            child: Text(context.l10n.retry),
          ),
        ],
      ),
    );
  }
}
