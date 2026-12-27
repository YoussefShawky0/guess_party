import 'package:flutter/material.dart';

import 'friend_add_control.dart';

/// The room kept next to a player on Game Over: the friend control and, in
/// Online Mode, the ⋮. Both are 48x48 touch targets. Side by side when there
/// is room, else one over the other, so a narrow podium column never overflows.
class GameOverControlSlot extends StatelessWidget {
  const GameOverControlSlot({
    super.key,
    this.friend,
    this.options,
    this.reserveOptions = false,
  });

  final Widget? friend;

  /// Null for me: the room stays, so every row and column lines up.
  final Widget? options;

  /// False in Shared-Device Mode, where only the friend control has room.
  final bool reserveOptions;

  @override
  Widget build(BuildContext context) {
    final friendBox = SizedBox.square(
      dimension: friendAddControlSize,
      child: friend,
    );
    if (!reserveOptions) return friendBox;
    final optionsBox = SizedBox.square(
      dimension: friendAddControlSize,
      child: options,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final children = [friendBox, optionsBox];
        return constraints.maxWidth >= 2 * friendAddControlSize
            ? Row(mainAxisSize: MainAxisSize.min, children: children)
            : Column(mainAxisSize: MainAxisSize.min, children: children);
      },
    );
  }
}
