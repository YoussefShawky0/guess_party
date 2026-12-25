import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';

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
                        // The emoji is data from the server, not decoration
                        // we drew, so it stays.
                        ExcludeSemantics(
                          child: Text(
                            data.emoji,
                            textScaler: TextScaler.noScaling,
                            style: Theme.of(context).textTheme.labelLarge!
                                .copyWith(fontSize: 28, height: 1.2),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          data.label,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelLarge!
                              .copyWith(
                                fontSize: 13,
                                height: 1.2,
                                color: colors.textPrimary,
                              ),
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
