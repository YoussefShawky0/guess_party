import 'package:flutter/material.dart';

/// Hides [child] under a silver cover that the player rubs away with a
/// finger, like a lottery scratch card.
///
/// Once [revealThreshold] of the cover has been scratched, the rest fades out
/// on its own and [onRevealed] is called once. Screen readers get a tap
/// action that reveals everything, since they cannot scratch.
class ScratchCard extends StatefulWidget {
  /// Share of the cover (0..1) that must be scratched before it clears.
  final double revealThreshold;

  /// Brush radius in logical pixels.
  final double brushRadius;

  /// Shown on the cover, e.g. "Scratch to reveal".
  final String coverLabel;

  final VoidCallback? onRevealed;
  final Widget child;

  const ScratchCard({
    super.key,
    required this.coverLabel,
    required this.child,
    this.onRevealed,
    this.revealThreshold = 0.5,
    this.brushRadius = 26,
  });

  @override
  State<ScratchCard> createState() => _ScratchCardState();
}

class _ScratchCardState extends State<ScratchCard> {
  /// The cover is split into a grid; a cell counts as scratched once the
  /// brush has touched its center.
  static const _gridSize = 16;

  final List<Offset?> _strokes = [];
  final Set<int> _scratchedCells = {};
  Size _size = Size.zero;
  bool _revealed = false;

  void _scratch(Offset point) {
    if (_revealed || _size.isEmpty) return;
    final cellW = _size.width / _gridSize;
    final cellH = _size.height / _gridSize;
    final r = widget.brushRadius;
    final minX = ((point.dx - r) / cellW).floor().clamp(0, _gridSize - 1);
    final maxX = ((point.dx + r) / cellW).floor().clamp(0, _gridSize - 1);
    final minY = ((point.dy - r) / cellH).floor().clamp(0, _gridSize - 1);
    final maxY = ((point.dy + r) / cellH).floor().clamp(0, _gridSize - 1);
    for (var x = minX; x <= maxX; x++) {
      for (var y = minY; y <= maxY; y++) {
        final center = Offset((x + 0.5) * cellW, (y + 0.5) * cellH);
        if ((center - point).distance <= r) {
          _scratchedCells.add(y * _gridSize + x);
        }
      }
    }
    setState(() => _strokes.add(point));
    if (_scratchedCells.length / (_gridSize * _gridSize) >=
        widget.revealThreshold) {
      _reveal();
    }
  }

  void _endStroke() {
    if (_strokes.isNotEmpty && _strokes.last != null) _strokes.add(null);
  }

  void _reveal() {
    if (_revealed) return;
    setState(() => _revealed = true);
    widget.onRevealed?.call();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Stack(
      // Centred, so a cover wider than the secret doesn't push it to one side.
      alignment: Alignment.center,
      children: [
        // The secret, laid out normally so the card keeps its size.
        ExcludeSemantics(excluding: !_revealed, child: widget.child),
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _revealed,
            child: AnimatedOpacity(
              key: const Key('scratch-cover'),
              opacity: _revealed ? 0 : 1,
              duration: reduceMotion
                  ? Duration.zero
                  : const Duration(milliseconds: 350),
              child: Semantics(
                button: true,
                label: widget.coverLabel,
                onTap: _reveal,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    _size = constraints.biggest;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onPanStart: (d) => _scratch(d.localPosition),
                      onPanUpdate: (d) => _scratch(d.localPosition),
                      onPanEnd: (_) => _endStroke(),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: CustomPaint(
                          size: constraints.biggest,
                          painter: _CoverPainter(
                            strokes: _strokes,
                            brushRadius: widget.brushRadius,
                            label: widget.coverLabel,
                            textDirection: Directionality.of(context),
                            labelStyle:
                                Theme.of(context).textTheme.labelLarge ??
                                const TextStyle(),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _CoverPainter extends CustomPainter {
  static const _ink = Color(0xFF5B6472);

  final List<Offset?> strokes;
  final double brushRadius;
  final String label;
  final TextDirection textDirection;
  final TextStyle labelStyle;

  _CoverPainter({
    required this.strokes,
    required this.brushRadius,
    required this.label,
    required this.textDirection,
    required this.labelStyle,
  });

  /// Icon and label in the middle of the cover. Painted inside the cover's
  /// layer (not as a child widget) so the brush rubs them away too.
  void _paintLabel(Canvas canvas, Size size) {
    final icon = TextPainter(
      text: TextSpan(
        text: String.fromCharCode(Icons.touch_app_rounded.codePoint),
        style: TextStyle(
          fontFamily: Icons.touch_app_rounded.fontFamily,
          package: Icons.touch_app_rounded.fontPackage,
          fontSize: 32,
          color: _ink,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    final text = TextPainter(
      text: TextSpan(
        text: label,
        style: labelStyle.copyWith(color: _ink, fontSize: 18),
      ),
      textAlign: TextAlign.center,
      textDirection: textDirection,
    )..layout(maxWidth: size.width - 32);
    final top = (size.height - icon.height - 8 - text.height) / 2;
    icon.paint(canvas, Offset((size.width - icon.width) / 2, top));
    text.paint(
      canvas,
      Offset((size.width - text.width) / 2, top + icon.height + 8),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Paint into a layer so the clear strokes punch holes in the cover only.
    canvas.saveLayer(Offset.zero & size, Paint());
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFD7DCE3), Color(0xFFAEB6C2), Color(0xFFE6E9EE)],
        ).createShader(rect),
    );
    _paintLabel(canvas, size);

    final eraser = Paint()
      ..blendMode = BlendMode.clear
      ..strokeWidth = brushRadius * 2
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < strokes.length; i++) {
      final p = strokes[i];
      if (p == null) continue;
      final next = i + 1 < strokes.length ? strokes[i + 1] : null;
      if (next != null) {
        canvas.drawLine(p, next, eraser);
      } else {
        canvas.drawCircle(p, brushRadius, eraser..style = PaintingStyle.fill);
        eraser.style = PaintingStyle.stroke;
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CoverPainter old) => true;
}
