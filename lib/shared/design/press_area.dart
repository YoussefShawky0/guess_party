import 'package:flutter/material.dart';

/// A tap area that answers a press without any ink: no splash, no highlight
/// box. The caller draws the pressed look from [builder] (see [PressScale]).
///
/// Keyboard: it takes focus, Enter and Space tap it, and the focus shows as a
/// ring of [focusColor] round the area.
class PressArea extends StatefulWidget {
  const PressArea({
    super.key,
    required this.onTap,
    required this.builder,
    required this.focusColor,
    this.focusRadius = 16,
  });

  final VoidCallback? onTap;
  final Widget Function(BuildContext context, bool pressed) builder;
  final Color focusColor;
  final double focusRadius;

  @override
  State<PressArea> createState() => _PressAreaState();
}

class _PressAreaState extends State<PressArea> {
  bool _pressed = false;
  bool _focused = false;

  void _press(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final onTap = widget.onTap;
    return FocusableActionDetector(
      enabled: onTap != null,
      mouseCursor: onTap == null
          ? SystemMouseCursors.basic
          : SystemMouseCursors.click,
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            onTap?.call();
            return null;
          },
        ),
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: onTap == null ? null : (_) => _press(true),
        onTapUp: onTap == null ? null : (_) => _press(false),
        onTapCancel: onTap == null ? null : () => _press(false),
        onTap: onTap,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.focusRadius),
            border: _focused
                ? Border.all(color: widget.focusColor, width: 3)
                : null,
          ),
          child: widget.builder(context, _pressed && onTap != null),
        ),
      ),
    );
  }
}

/// Presses its child in a little while [pressed]. With reduced motion nothing
/// moves.
class PressScale extends StatelessWidget {
  const PressScale({
    super.key,
    required this.pressed,
    required this.child,
    this.scale = .92,
  });

  final bool pressed;
  final double scale;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return AnimatedScale(
      scale: pressed && !still ? scale : 1,
      duration: still ? Duration.zero : const Duration(milliseconds: 90),
      curve: Curves.easeOut,
      child: child,
    );
  }
}
