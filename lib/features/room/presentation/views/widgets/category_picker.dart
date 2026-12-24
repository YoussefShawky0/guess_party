import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'category_catalog.dart';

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

  /// Server key to server name, in server order.
  final Map<String, String> categories;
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
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: colors.textPrimary,
              ),
            ),
            if (status == CategoriesStatus.ready)
              TextButton(
                key: const Key('all-categories-button'),
                onPressed: enabled ? () => _openAll(context) : null,
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  foregroundColor: colors.textMuted,
                ),
                child: Text(l10n.createAllCategories(categories.length)),
              ),
          ],
        ),
        SizedBox(height: tokens.spacing.sm),
        switch (status) {
          CategoriesStatus.loading => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(
              child: CircularProgressIndicator(key: Key('categories-loading')),
            ),
          ),
          CategoriesStatus.ready => CategoryTileGrid(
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
        emoji: surpriseEmoji,
        label: l10n.createSurpriseUs,
      ),
      for (final key in keys)
        CategoryTileData(
          key: key,
          emoji: categoryEmoji(key),
          label: l10n.categoryName(key, categories[key] ?? key),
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

class CategoryTileData {
  const CategoryTileData({
    required this.key,
    required this.emoji,
    required this.label,
  });

  /// Null is "Surprise us".
  final String? key;
  final String emoji;
  final String label;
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
            style: TextStyle(color: colors.textPrimary, fontSize: 15),
          ),
          SizedBox(height: tokens.spacing.sm),
          TextButton(
            key: const Key('categories-retry'),
            onPressed: onRetry,
            style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
            child: Text(context.l10n.retry),
          ),
        ],
      ),
    );
  }
}

/// Tiles in rows of three.
class CategoryTileGrid extends StatelessWidget {
  const CategoryTileGrid({
    super.key,
    required this.tiles,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  static const columns = 3;

  final List<CategoryTileData> tiles;
  final String? selected;
  final bool enabled;
  final ValueChanged<String?> onSelected;

  @override
  Widget build(BuildContext context) {
    final gap = GameTokens.of(context).spacing.sm + 1;
    final rows = <Widget>[];
    for (var start = 0; start < tiles.length; start += columns) {
      final chunk = tiles.skip(start).take(columns).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(
                  child: i < chunk.length
                      ? CategoryTile(
                          data: chunk[i],
                          selected: chunk[i].key == selected,
                          enabled: enabled,
                          onTap: () => onSelected(chunk[i].key),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
      if (start + columns < tiles.length) rows.add(SizedBox(height: gap));
    }
    return Column(children: rows);
  }
}

class CategoryTile extends StatelessWidget {
  const CategoryTile({
    super.key,
    required this.data,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final CategoryTileData data;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final gold = tokens.reward.gold;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(tokens.radius.md),
      side: BorderSide(color: selected ? gold : Colors.transparent, width: 2),
    );

    return Semantics(
      button: true,
      selected: selected,
      enabled: enabled,
      label: data.label,
      excludeSemantics: true,
      onTap: enabled ? onTap : null,
      child: Material(
        key: Key('category-tile-${data.key ?? 'surprise'}'),
        color: selected
            ? Color.alphaBlend(gold.withValues(alpha: 0.14), colors.surface)
            : colors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: enabled ? onTap : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 86),
            child: Stack(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4,
                    vertical: 10,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ExcludeSemantics(
                          child: Text(
                            data.emoji,
                            textScaler: TextScaler.noScaling,
                            style: const TextStyle(fontSize: 28, height: 1.2),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: colors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (selected)
                  PositionedDirectional(
                    top: 4,
                    end: 4,
                    child: Icon(
                      Icons.check_circle_rounded,
                      key: const Key('category-selected-check'),
                      size: 16,
                      color: gold,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
