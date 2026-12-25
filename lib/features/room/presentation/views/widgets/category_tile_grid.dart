import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';

import 'category_catalog.dart';

/// Every choice as a tile, in rows of three.
class CategoryTileGrid extends StatelessWidget {
  const CategoryTileGrid({
    super.key,
    required this.choices,
    required this.selected,
    required this.enabled,
    required this.onSelected,
  });

  final List<CategoryChoice> choices;
  final String? selected;
  final bool enabled;
  final ValueChanged<String?> onSelected;

  static const columns = 3;

  @override
  Widget build(BuildContext context) {
    final gap = GameTokens.of(context).spacing.sm + 1;
    final height = _tileHeight(context);
    final rows = <Widget>[];
    for (var start = 0; start < choices.length; start += columns) {
      rows.add(
        SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < columns; i++) ...[
                if (i > 0) SizedBox(width: gap),
                Expanded(
                  child: start + i < choices.length
                      ? _tile(choices[start + i])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
      if (start + columns < choices.length) rows.add(SizedBox(height: gap));
    }
    return Column(children: rows);
  }

  Widget _tile(CategoryChoice choice) => CategoryTile(
    data: choice,
    selected: choice.key == selected,
    enabled: enabled,
    onTap: () => onSelected(choice.key),
  );

  /// Two label lines are always reserved so that the rows stay even at any
  /// text size.
  double _tileHeight(BuildContext context) {
    final painter = TextPainter(
      text: TextSpan(text: '0\n0', style: _tileStyle(context, 13)),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final labelHeight = painter.height;
    painter.dispose();
    return 2 * _tilePadding + _tileLabelGap + _pictureSize + labelHeight;
  }
}

const _pictureSize = 56.0;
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

  final CategoryChoice data;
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
                      Image.asset(
                        data.picture,
                        width: _pictureSize,
                        height: _pictureSize,
                        cacheWidth: 224,
                        excludeFromSemantics: true,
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
    );
  }
}
