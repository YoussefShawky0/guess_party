import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'crew_scene_art.dart';
import 'crew_scene_frame.dart';

/// The tap area over the lamp: at least 64 by 64, one button for a screen
/// reader, reachable and visible with a keyboard.
class CrewLampButton extends StatefulWidget {
  const CrewLampButton({
    super.key,
    required this.frame,
    required this.isOn,
    required this.onToggle,
  });

  final CrewFrame frame;
  final bool isOn;
  final VoidCallback onToggle;

  @override
  State<CrewLampButton> createState() => _CrewLampButtonState();
}

class _CrewLampButtonState extends State<CrewLampButton> {
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final frame = widget.frame;
    final width = math.max(64.0, 96 * frame.lampScale);
    final height = math.max(64.0, 64 * frame.lampScale);
    final l10n = context.l10n;
    return Positioned(
      left: frame.lampX - width / 2,
      top: frame.lampTop + 16 * frame.lampScale - height / 2,
      width: width,
      height: height,
      child: Semantics(
        container: true,
        button: true,
        label: widget.isOn ? l10n.lampTurnOff : l10n.lampTurnOn,
        excludeSemantics: true,
        onTap: widget.onToggle,
        child: FocusableActionDetector(
          mouseCursor: SystemMouseCursors.click,
          onShowFocusHighlight: (value) => setState(() => _focused = value),
          actions: {
            ActivateIntent: CallbackAction<ActivateIntent>(
              onInvoke: (_) {
                widget.onToggle();
                return null;
              },
            ),
          },
          child: GestureDetector(
            key: const Key('crew-lamp'),
            behavior: HitTestBehavior.opaque,
            onTap: widget.onToggle,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: _focused
                    ? Border.all(color: CrewSceneColors.onGlass, width: 3)
                    : null,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
