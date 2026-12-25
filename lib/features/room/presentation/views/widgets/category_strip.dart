import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/shimmer.dart';

import 'category_catalog.dart';

/// Every category as a small picture in one sideways row.
class CategoryStrip extends StatefulWidget {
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
  State<CategoryStrip> createState() => _CategoryStripState();
}

class _CategoryStripState extends State<CategoryStrip> {
  static const _tile = 56.0;
  static const _gap = 9.0;
  static const _padding = 18.0;
  final _scroll = ScrollController();
  bool _reduceMotion = false;
  double? _viewportWidth;

  int _index(CategoryStrip strip) =>
      strip.choices.indexWhere((choice) => choice.key == strip.selected);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (reduceMotion && !_reduceMotion) _reveal(jump: true);
    _reduceMotion = reduceMotion;
  }

  @override
  void didUpdateWidget(CategoryStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.status != CategoriesStatus.ready) return;
    final entering =
        oldWidget.status != CategoriesStatus.ready || oldWidget.choices.isEmpty;
    if (entering ||
        oldWidget.choices.length != widget.choices.length ||
        _index(oldWidget) != _index(widget)) {
      _reveal(jump: entering);
    }
  }

  void _reveal({required bool jump}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final index = _index(widget);
      if (index < 0) return;
      final position = _scroll.position;
      final offset = position.pixels;
      final tileStart = _padding + index * (_tile + _gap);
      final start = index == 0 ? 0.0 : tileStart;
      final end =
          tileStart +
          _tile +
          (index == widget.choices.length - 1 ? _padding : 0);
      final target = math
          .min(start, math.max(offset, end - position.viewportDimension))
          .clamp(0.0, position.maxScrollExtent);
      if (target == offset && !position.isScrollingNotifier.value) return;
      if (jump || _reduceMotion || target == offset) {
        _scroll.jumpTo(target);
      } else {
        unawaited(
          _scroll.animateTo(
            target,
            duration: const GameMotion().base,
            curve: Curves.easeOutCubic,
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _tile,
      child: widget.status == CategoriesStatus.ready
          ? _choices()
          : _placeholders(),
    );
  }

  Widget _choices() {
    final cacheWidth = (44 * MediaQuery.devicePixelRatioOf(context)).ceil();
    return LayoutBuilder(
      builder: (context, bounds) {
        if (_viewportWidth != bounds.maxWidth) {
          _viewportWidth = bounds.maxWidth;
          _reveal(jump: true);
        }
        return ListView.builder(
          controller: _scroll,
          primary: false,
          scrollDirection: Axis.horizontal,
          physics: widget.enabled ? null : const NeverScrollableScrollPhysics(),
          padding: const EdgeInsetsDirectional.only(
            start: _padding,
            end: _padding - _gap,
          ),
          itemCount: widget.choices.length,
          itemExtent: _tile + _gap,
          itemBuilder: (context, index) => Padding(
            padding: const EdgeInsetsDirectional.only(end: _gap),
            child: _choice(widget.choices[index], cacheWidth),
          ),
        );
      },
    );
  }

  Widget _choice(CategoryChoice choice, int cacheWidth) {
    final selected = choice.key == widget.selected;
    final onTap = widget.enabled ? () => widget.onSelected(choice.key) : null;
    const radius = BorderRadius.all(Radius.circular(18));
    return Semantics(
      key: Key('category-tile-${choice.key ?? 'surprise'}'),
      button: true,
      selected: selected,
      enabled: widget.enabled,
      label: choice.label,
      onTap: onTap,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: _tile,
        child: Material(
          color: AppColors.of(context).surface,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: selected
                ? const BorderSide(color: AppColors.rewardGold, width: 3)
                : BorderSide.none,
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: radius,
            splashFactory: _reduceMotion ? NoSplash.splashFactory : null,
            child: Center(
              child: Image.asset(
                choice.picture,
                width: 44,
                height: 44,
                cacheWidth: cacheWidth,
                excludeFromSemantics: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _placeholders() {
    final loading = widget.status == CategoriesStatus.loading;
    return ExcludeSemantics(
      child: LayoutBuilder(
        builder: (context, bounds) {
          final count = ((bounds.maxWidth - _padding) / (_tile + _gap)).ceil();
          final row = Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < count; i++) ...[
                if (i > 0) const SizedBox(width: _gap),
                if (loading)
                  const ShimmerBlock(width: _tile, height: _tile, radius: 18)
                else
                  Container(
                    width: _tile,
                    height: _tile,
                    decoration: BoxDecoration(
                      color: AppColors.of(
                        context,
                      ).surface.withValues(alpha: .55),
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
              ],
            ],
          );
          return Padding(
            padding: const EdgeInsetsDirectional.only(start: _padding),
            child: ClipRect(
              child: OverflowBox(
                alignment: AlignmentDirectional.centerStart,
                maxWidth: double.infinity,
                child: loading ? Shimmer(label: '', child: row) : row,
              ),
            ),
          );
        },
      ),
    );
  }
}
