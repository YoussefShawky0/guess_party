import 'package:flutter/material.dart';

/// One face of the role reveal playing card: a rounded face sitting on a
/// darker bottom edge, like `GameButton`, so the card reads as a solid object.
///
/// The frame fills whatever size it is given; the screen decides the card's
/// shape, never the text inside it.
class RevealCardFrame extends StatelessWidget {
  const RevealCardFrame({
    super.key,
    required this.face,
    required this.edge,
    required this.child,
    this.borderColor,
  });

  static const double radius = 24;
  static const double edgeDepth = 6;

  final Color face;
  final Color edge;
  final Color? borderColor;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: edge,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: edgeDepth),
        child: Container(
          key: const Key('reveal-card-face'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: face,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor ?? Colors.white.withValues(alpha: 0.08),
              width: 2,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Lays [child] out at the full available width and shrinks it as a whole
/// when it is taller than the space (long names, large text scale), so the
/// card never grows or overflows.
class ScaleDownToFit extends StatelessWidget {
  const ScaleDownToFit({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(width: constraints.maxWidth, child: child),
      ),
    );
  }
}
