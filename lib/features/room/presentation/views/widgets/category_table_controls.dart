import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';

class CategoryTableControls extends StatelessWidget {
  const CategoryTableControls({
    super.key,
    required this.scale,
    required this.count,
    required this.onPrevious,
    required this.onNext,
    required this.onShowAll,
  });

  final double scale;

  /// Null while the categories load: the arrows are there but do nothing, and
  /// the link is left out, so nothing moves when they arrive.
  final int? count;
  final VoidCallback? onPrevious;
  final VoidCallback? onNext;
  final VoidCallback? onShowAll;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final target = math.max(48.0, 48 * scale);
    final count = this.count;
    final linkStyle = Theme.of(context).textTheme.labelLarge!.copyWith(
      fontSize: 15 * scale,
      fontWeight: FontWeight.w700,
      fontVariations: const [FontVariation('wght', 700)],
    );
    return Row(
      children: [
        _CategoryArrow(
          key: const Key('category-previous'),
          scale: scale,
          target: target,
          pointsRight: rtl,
          loading: count == null,
          label: l10n.createPreviousCategory,
          onPressed: onPrevious,
        ),
        Expanded(
          child: SizedBox(
            height: target,
            child: count == null
                ? null
                : TextButton(
                    key: const Key('all-categories-button'),
                    onPressed: onShowAll,
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.textMuted,
                      splashFactory: MediaQuery.disableAnimationsOf(context)
                          ? NoSplash.splashFactory
                          : null,
                      padding: EdgeInsets.fromLTRB(6, 12 * scale, 6, 0),
                      textStyle: linkStyle,
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(l10n.createAllCategories(count)),
                    ),
                  ),
          ),
        ),
        _CategoryArrow(
          key: const Key('category-next'),
          scale: scale,
          target: target,
          pointsRight: !rtl,
          loading: count == null,
          label: l10n.createNextCategory,
          onPressed: onNext,
        ),
      ],
    );
  }
}

class _CategoryArrow extends StatelessWidget {
  const _CategoryArrow({
    super.key,
    required this.scale,
    required this.target,
    required this.pointsRight,
    required this.loading,
    required this.label,
    required this.onPressed,
  });

  final double scale;
  final double target;
  final bool pointsRight;
  final bool loading;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final button = SizedBox.square(
      dimension: target,
      child: IconButton(
        onPressed: onPressed,
        padding: EdgeInsets.zero,
        style: IconButton.styleFrom(
          shape: const CircleBorder(),
          splashFactory: MediaQuery.disableAnimationsOf(context)
              ? NoSplash.splashFactory
              : null,
        ),
        icon: Container(
          width: 48 * scale,
          height: 48 * scale,
          decoration: BoxDecoration(
            color: onPressed == null && !loading
                ? CrewSceneColors.lamp.withValues(alpha: .55)
                : CrewSceneColors.lamp,
            shape: BoxShape.circle,
            border: Border.all(color: CrewSceneColors.ink, width: 4 * scale),
          ),
          child: Center(
            child: CustomPaint(
              size: Size.square(10 * scale),
              painter: _Chevron(pointsRight),
            ),
          ),
        ),
      ),
    );
    return Semantics(
      container: true,
      button: true,
      enabled: onPressed != null,
      label: label,
      onTap: onPressed,
      excludeSemantics: true,
      child: onPressed == null
          ? button
          : Tooltip(message: label, excludeFromSemantics: true, child: button),
    );
  }
}

class _Chevron extends CustomPainter {
  const _Chevron(this.pointsRight);

  final bool pointsRight;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width / 10;
    final tail = (pointsRight ? 3.5 : 6.5) * unit;
    final tip = (pointsRight ? 6.5 : 3.5) * unit;
    canvas.drawPath(
      Path()
        ..moveTo(tail, 3 * unit)
        ..lineTo(tip, 6 * unit)
        ..lineTo(tail, 9 * unit),
      Paint()
        ..color = AppColors.textDark
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2 * unit
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_Chevron oldDelegate) =>
      pointsRight != oldDelegate.pointsRight;
}

class CategoryTableGesture extends StatefulWidget {
  const CategoryTableGesture({
    super.key,
    required this.onTap,
    required this.onWalk,
    required this.child,
  });

  final VoidCallback? onTap;
  final ValueChanged<int>? onWalk;
  final Widget child;

  @override
  State<CategoryTableGesture> createState() => _CategoryTableGestureState();
}

class _CategoryTableGestureState extends State<CategoryTableGesture> {
  double _drag = 0;

  void _endDrag(DragEndDetails details) {
    final dragged = _drag.abs() >= 16;
    final travel = dragged ? _drag : details.primaryVelocity!;
    if (dragged || travel.abs() >= 250) {
      final rtl = Directionality.of(context) == TextDirection.rtl;
      widget.onWalk?.call((travel > 0) == rtl ? 1 : -1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canWalk = widget.onWalk != null;
    return GestureDetector(
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onHorizontalDragStart: canWalk ? (_) => _drag = 0 : null,
      onHorizontalDragUpdate: canWalk
          ? (event) => _drag += event.primaryDelta!
          : null,
      onHorizontalDragEnd: canWalk ? _endDrag : null,
      child: widget.child,
    );
  }
}
