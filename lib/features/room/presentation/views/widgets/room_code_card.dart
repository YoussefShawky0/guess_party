import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'room_code_boxes.dart';

class RoomCodeCard extends StatelessWidget {
  const RoomCodeCard({super.key, required this.roomCode});

  final String roomCode;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    void copy() => Clipboard.setData(ClipboardData(text: roomCode));
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 282),
        child: Semantics(
          button: true,
          label: '${l10n.roomCode}: $roomCode. ${l10n.copyCode}',
          onTap: copy,
          excludeSemantics: true,
          child: Tooltip(
            message: l10n.copyCode,
            child: InkWell(
              borderRadius: BorderRadius.circular(13),
              onTap: copy,
              child: RoomCodeBoxes(code: roomCode, editable: false),
            ),
          ),
        ),
      ),
    );
  }
}
