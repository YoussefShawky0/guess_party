import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';

import 'category_catalog.dart';
import 'category_table_art.dart';
import 'category_table_card.dart';
import 'category_table_controls.dart';

/// The table under the lamp with the chosen category as a big card.
class CategoryTableScene extends StatefulWidget {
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

  final List<CategoryChoice> choices;
  final String? selected;
  final ValueChanged<String?> onSelected;
  final VoidCallback onShowAll;
  final VoidCallback onRetry;

  final String? failureMessage;

  /// Height of the status bar, which the scene is drawn behind.
  final double topInset;
  final bool enabled;

  @override
  State<CategoryTableScene> createState() => _CategoryTableSceneState();
}

class _CategoryTableSceneState extends State<CategoryTableScene>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const GameMotion().base,
    value: 1,
  );
  bool _reduceMotion = false;
  int _cacheWidth = 116;
  int? _requestedIndex;
  int? _requestedStep;
  int _slideDirection = 1;

  bool get _ready =>
      widget.status == CategoriesStatus.ready && widget.choices.isNotEmpty;

  int _index(CategoryTableScene scene) => math.max(
    0,
    scene.choices.indexWhere((choice) => choice.key == scene.selected),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = MediaQuery.disableAnimationsOf(context);
    if (_reduceMotion) _motion.value = 1;
    _cacheWidth = (116 * 1.15 * MediaQuery.devicePixelRatioOf(context)).ceil();
    _precacheNeighbours();
  }

  @override
  void didUpdateWidget(CategoryTableScene oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldIndex = _index(oldWidget);
    final index = _index(widget);
    if (_ready &&
        oldWidget.status == CategoriesStatus.ready &&
        oldWidget.choices.isNotEmpty &&
        oldWidget.choices[oldIndex].key != widget.choices[index].key) {
      final count = widget.choices.length;
      final from = widget.choices.indexWhere(
        (choice) => choice.key == oldWidget.choices[oldIndex].key,
      );
      final forward = (index - from) % count;
      _slideDirection = _requestedIndex == index && _requestedStep != null
          ? _requestedStep!
          : (forward <= count / 2 ? 1 : -1);
      if (!_reduceMotion) _motion.forward(from: 0);
    } else if (!_ready || oldWidget.status != CategoriesStatus.ready) {
      _motion.value = 1;
    }
    _requestedIndex = null;
    _requestedStep = null;
    if (oldWidget.status != widget.status ||
        oldWidget.selected != widget.selected ||
        !identical(oldWidget.choices, widget.choices)) {
      _precacheNeighbours();
    }
  }

  void _precacheNeighbours() {
    if (!_ready || widget.choices.length < 2) return;
    final count = widget.choices.length;
    final index = _index(widget);
    final pictures = {
      widget.choices[(index - 1) % count].picture,
      widget.choices[(index + 1) % count].picture,
    };
    for (final picture in pictures) {
      unawaited(
        precacheImage(
          ResizeImage.resizeIfNeeded(_cacheWidth, null, AssetImage(picture)),
          context,
        ),
      );
    }
  }

  void _walk(int step) {
    if (!_ready || !widget.enabled || widget.choices.length < 2) return;
    // More than one input can arrive before the parent rebuilds its selection.
    final index =
        ((_requestedIndex ?? _index(widget)) + step) % widget.choices.length;
    _requestedIndex = index;
    _requestedStep = step;
    widget.onSelected(widget.choices[index].key);
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final width = constraints.maxWidth;
      final scale = math.min(width / 360, 1.15);
      if (scale <= 0) return SizedBox(height: widget.topInset);
      final inset = widget.topInset;
      final drawingLeft = (width - 360 * scale) / 2;
      final radius = Radius.circular(34 * scale);
      return SizedBox(
        height: inset + 368 * scale,
        child: ClipRRect(
          borderRadius: BorderRadius.only(
            bottomLeft: radius,
            bottomRight: radius,
          ),
          child: ColoredBox(
            color: CrewSceneColors.sky,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CategoryTableArt(
                  scale: scale,
                  inset: inset,
                  width: width,
                  table: false,
                ),
                CategoryTableArt(
                  scale: scale,
                  inset: inset,
                  width: width,
                  table: true,
                ),
                Positioned(
                  left: drawingLeft + 98 * scale,
                  top: inset + 88 * scale,
                  width: 164 * scale,
                  height: 216 * scale,
                  child: _card(context, scale),
                ),
                if (_ready || widget.status == CategoriesStatus.loading)
                  PositionedDirectional(
                    start: drawingLeft + 28 * scale,
                    end: drawingLeft + 28 * scale,
                    top: inset + 326 * scale - math.max(48, 48 * scale) / 2,
                    child: CategoryTableControls(
                      scale: scale,
                      count: _ready
                          ? widget.choices
                                .where((choice) => choice.key != null)
                                .length
                          : null,
                      onPrevious: _ready && _canWalk ? () => _walk(-1) : null,
                      onNext: _ready && _canWalk ? () => _walk(1) : null,
                      onShowAll: widget.enabled ? widget.onShowAll : null,
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  bool get _canWalk => widget.enabled && widget.choices.length > 1;

  Widget _card(BuildContext context, double scale) {
    final choice = _ready ? widget.choices[_index(widget)] : null;
    final readingDirection = Directionality.of(context) == TextDirection.ltr
        ? 1
        : -1;
    final card = AnimatedBuilder(
      key: const Key('category-card'),
      animation: _motion,
      builder: (context, _) => CategoryTableCard(
        status: widget.status,
        choice: choice,
        cacheWidth: _cacheWidth,
        scale: scale,
        slide: _reduceMotion
            ? 0
            : (1 - Curves.easeOutCubic.transform(_motion.value)) *
                  _slideDirection *
                  readingDirection,
        onRetry: widget.enabled ? widget.onRetry : null,
        failureMessage: widget.failureMessage,
      ),
    );
    if (choice == null) return card;
    final onShowAll = widget.enabled ? widget.onShowAll : null;
    return Semantics(
      container: true,
      excludeSemantics: true,
      enabled: widget.enabled,
      label: context.l10n.createCategoryQuestion,
      value: choice.label,
      increasedValue: _canWalk ? _neighbourLabel(1) : null,
      decreasedValue: _canWalk ? _neighbourLabel(-1) : null,
      onIncrease: _canWalk ? () => _walk(1) : null,
      onDecrease: _canWalk ? () => _walk(-1) : null,
      onTap: onShowAll,
      child: CategoryTableGesture(
        onTap: onShowAll,
        onWalk: _canWalk ? _walk : null,
        child: card,
      ),
    );
  }

  String _neighbourLabel(int step) =>
      widget.choices[(_index(widget) + step) % widget.choices.length].label;
}
