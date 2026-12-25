import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/shimmer.dart';
import 'package:guess_party/shared/design/soft_text.dart';

const _gap = 10.0;
const _radius = 18.0;
const _padding = EdgeInsets.fromLTRB(4, 9, 4, 10);

/// One small setup tile: a soft label over the value. Tapping opens the
/// sheet where the value is changed.
class SetupTileSpec {
  const SetupTileSpec({
    required this.id,
    required this.label,
    required this.value,
    required this.possible,
    this.spokenValue,
    this.onTap,
  });

  /// The key of the tile.
  final String id;
  final String label;
  final String value;

  /// What a screen reader says when [value] is shortened to fit.
  final String? spokenValue;

  /// Every text [value] can be, so that the layout does not change when a
  /// value does.
  final List<String> possible;

  /// Null: shown but not tappable.
  final VoidCallback? onTap;
}

TextStyle _labelStyle(BuildContext context) => softText(context);

TextStyle _valueStyle(BuildContext context) => softText(
  context,
  size: 23,
  weight: 800,
  color: AppColors.of(context).textPrimary,
).copyWith(height: 1.25);

Size _measure(BuildContext context, String text, TextStyle style) {
  final painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    maxLines: 1,
  )..layout();
  final size = painter.size;
  painter.dispose();
  return size;
}

/// Equal tiles side by side. When the longest label or value does not fit a
/// tile at the current text size they become full-width rows instead. With
/// [placeholder] the tiles are shimmer blocks of the same size.
class SetupTileRow extends StatelessWidget {
  const SetupTileRow({
    super.key,
    required this.specs,
    this.placeholder = false,
  });

  final List<SetupTileSpec> specs;
  final bool placeholder;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      for (final spec in specs)
        placeholder
            ? ShimmerBlock(height: _tileHeight(context), radius: _radius)
            : _SetupTile(spec: spec),
    ];
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileWidth =
            (constraints.maxWidth - _gap * (specs.length - 1)) / specs.length;
        final inner = tileWidth - _padding.horizontal;
        final fits = specs.every(
          (s) =>
              _measure(context, s.label, _labelStyle(context)).width <= inner &&
              s.possible.every(
                (text) =>
                    _measure(context, text, _valueStyle(context)).width <=
                    inner,
              ),
        );
        if (fits) {
          return Row(
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: _gap),
                Expanded(child: tiles[i]),
              ],
            ],
          );
        }
        return Column(
          children: [
            for (var i = 0; i < tiles.length; i++) ...[
              if (i > 0) const SizedBox(height: _gap),
              SizedBox(width: double.infinity, child: tiles[i]),
            ],
          ],
        );
      },
    );
  }

  double _tileHeight(BuildContext context) =>
      _padding.vertical +
      _measure(context, '0', _labelStyle(context)).height +
      _measure(context, '0', _valueStyle(context)).height;
}

class _SetupTile extends StatelessWidget {
  const _SetupTile({required this.spec});

  final SetupTileSpec spec;

  @override
  Widget build(BuildContext context) {
    final onTap = spec.onTap;
    return Semantics(
      button: true,
      enabled: onTap != null,
      label: spec.label,
      value: spec.spokenValue ?? spec.value,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(_radius),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key(spec.id),
          onTap: onTap,
          child: Padding(
            padding: _padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  spec.label,
                  textAlign: TextAlign.center,
                  style: _labelStyle(context),
                ),
                Text(
                  spec.value,
                  textAlign: TextAlign.center,
                  style: _valueStyle(context),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
