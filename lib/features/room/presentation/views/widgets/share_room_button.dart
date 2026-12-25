import 'package:flutter/material.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:share_plus/share_plus.dart';

class ShareRoomButton extends StatelessWidget {
  const ShareRoomButton({super.key, required this.roomCode});

  final String roomCode;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: GameButton(
        label: context.l10n.waitingStageShare,
        variant: GameButtonVariant.reward,
        size: GameButtonSize.md,
        onPressed: () {
          SharePlus.instance.share(
            ShareParams(text: context.l10n.shareRoomMessage(roomCode)),
          );
        },
      ),
    );
  }
}
