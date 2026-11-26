import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A card that turns over in 3D (around the vertical axis) from [front] to
/// [back] when [isFlipped] becomes true.
///
/// It only animates front -> back. Going back to the front is instant, so a
/// secret on the back is never shown on the way back. Give each new owner of
/// the secret a new [Key] so the card starts face down.
///
/// With reduce motion on (`MediaQuery.disableAnimations`) it switches faces
/// without the turn.
class FlipCard extends StatefulWidget {
  static const flipDuration = Duration(milliseconds: 650);

  final Widget front;
  final Widget back;
  final bool isFlipped;

  /// Called when the face-down card is tapped.
  final VoidCallback? onTap;

  const FlipCard({
    super.key,
    required this.front,
    required this.back,
    required this.isFlipped,
    this.onTap,
  });

  @override
  State<FlipCard> createState() => _FlipCardState();
}

class _FlipCardState extends State<FlipCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: FlipCard.flipDuration,
    value: widget.isFlipped ? 1 : 0,
  );

  @override
  void didUpdateWidget(FlipCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isFlipped == oldWidget.isFlipped) return;
    if (widget.isFlipped && !MediaQuery.disableAnimationsOf(context)) {
      _controller.forward();
    } else {
      _controller.value = widget.isFlipped ? 1 : 0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.isFlipped ? null : widget.onTap,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(_controller.value);
          final angle = t * math.pi;
          final showBack = angle > math.pi / 2;
          // Lift the card toward the viewer in the middle of the turn.
          final lift = math.sin(angle);

          final transform = Matrix4.identity()
            ..setEntry(3, 2, 0.0012) // perspective
            ..rotateY(angle)
            ..scaleByDouble(1 + 0.06 * lift, 1 + 0.06 * lift, 1, 1);
          // The back face is drawn mirrored, then turned back to read right.
          if (showBack) transform.rotateY(math.pi);

          return Transform(
            alignment: Alignment.center,
            transform: transform,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.25 + 0.2 * lift),
                    blurRadius: 16 + 24 * lift,
                    offset: Offset(0, 8 + 12 * lift),
                  ),
                ],
              ),
              child: KeyedSubtree(
                key: ValueKey(showBack),
                child: showBack ? widget.back : widget.front,
              ),
            ),
          );
        },
      ),
    );
  }
}
