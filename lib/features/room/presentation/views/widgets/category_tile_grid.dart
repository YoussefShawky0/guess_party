import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/shimmer.dart';

import 'category_catalog.dart';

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

/// Tiles in rows of three.
class CategoryTileGrid extends StatelessWidget {
  const CategoryTileGrid({
    super.key,
    required this.tiles,
    required this.selected,
    required this.enabled,
    required this.onSelected,
    this.minimumTileCount = 0,
  });

  final List<CategoryTileData> tiles;
  final String? selected;
  final bool enabled;
  final ValueChanged<String?> onSelected;
  final int minimumTileCount;

  @override
  Widget build(BuildContext context) {
    return _TileRows(
      count: tiles.length < minimumTileCount ? minimumTileCount : tiles.length,
      tileAt: (index) {
        if (index >= tiles.length) return const SizedBox.shrink();
        final tile = tiles[index];
        return CategoryTile(
          data: tile,
          selected: tile.key == selected,
          enabled: enabled,
          onTap: () => onSelected(tile.key),
        );
      },
    );
  }
}

class CategoryLoadingGrid extends StatelessWidget {
  const CategoryLoadingGrid({super.key});

  static const tileCount = visibleCategoryCount + 1;

  @override
  Widget build(BuildContext context) {
    final radius = GameTokens.of(context).radius.md;
    return _TileRows(
      count: tileCount,
      tileAt: (_) => ShimmerBlock(radius: radius),
    );
  }
}

class _TileRows extends StatelessWidget {
  const _TileRows({required this.count, required this.tileAt});

  static const columns = 3;
  final int count;
  final Widget Function(int) tileAt;

  @override
  Widget build(BuildContext context) {
    final gap = GameTokens.of(context).spacing.sm + 1;
    final height = _tileHeight(context);
    final rows = <Widget>[];
    for (var start = 0; start < count; start += columns) {
      rows.add(
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(
                  child: start + i < count
                      ? tileAt(start + i)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
      if (start + columns < count) rows.add(SizedBox(height: gap));
    }
    return Column(children: rows);
  }

  double _tileHeight(BuildContext context) {
    final direction = Directionality.of(context);
    double measure(String text, double size, TextScaler scaler) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: _tileStyle(context, size)),
        textDirection: direction,
        textScaler: scaler,
      )..layout();
      final height = painter.height;
      painter.dispose();
      return height;
    }

    final emojiHeight = measure(surpriseEmoji, 28, TextScaler.noScaling);
    final labelHeight = measure('0\n0', 13, MediaQuery.textScalerOf(context));
    return (2 * _tilePadding + _tileLabelGap + emojiHeight + labelHeight).clamp(
      86.0,
      double.infinity,
    );
  }
}

const _tilePadding = 10.0;
const _tileLabelGap = 4.0;

TextStyle _tileStyle(BuildContext context, double size) => Theme.of(
  context,
).textTheme.labelLarge!.copyWith(fontSize: size, height: 1.2);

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
                    vertical: _tilePadding,
                  ),
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // The emoji is data from the server, not decoration
                        // we drew, so it stays.
                        ExcludeSemantics(
                          child: Text(
                            data.emoji,
                            textScaler: TextScaler.noScaling,
                            style: _tileStyle(context, 28),
                          ),
                        ),
                        const SizedBox(height: _tileLabelGap),
                        Text(
                          data.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: _tileStyle(
                            context,
                            13,
                          ).copyWith(color: colors.textPrimary),
                        ),
                      ],
                    ),
                  ),
                ),
                // The gold border alone would be colour as the only sign.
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
