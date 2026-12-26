import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';

class ChatSendButton extends StatelessWidget {
  const ChatSendButton({
    super.key,
    required this.sending,
    required this.onSend,
  });

  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 58,
    height: 55,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.buttonPrimaryEdge,
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: 5),
        child: Material(
          color: AppColors.buttonPrimary,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: IconButton(
            key: const Key('chat-send'),
            onPressed: sending ? null : onSend,
            tooltip: context.l10n.sendMessage,
            iconSize: 40,
            padding: EdgeInsets.zero,
            icon: sending
                ? SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(
                      value: MediaQuery.disableAnimationsOf(context)
                          ? 0.5
                          : null,
                      color: AppColors.textPrimary,
                      strokeWidth: 2,
                    ),
                  )
                : Transform.flip(
                    flipX: Directionality.of(context) == TextDirection.rtl,
                    child: const CustomPaint(
                      key: Key('chat-paper-plane'),
                      size: Size(40, 36),
                      painter: _PaperPlane(),
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}

class _PaperPlane extends CustomPainter {
  const _PaperPlane();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 44, size.height / 40);
    final outline = Paint()
      ..color = AppColors.talkPlaneOutline
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 3.6;
    void piece(Path path, Color color) {
      canvas.drawPath(path, Paint()..color = color);
      canvas.drawPath(path, outline);
    }

    piece(
      Path()
        ..moveTo(3, 20)
        ..lineTo(40, 4)
        ..lineTo(31, 36)
        ..lineTo(20, 26)
        ..close(),
      AppColors.talkPlanePaper,
    );
    outline.strokeWidth = 3;
    piece(
      Path()
        ..moveTo(20, 26)
        ..lineTo(40, 4)
        ..lineTo(16, 22)
        ..close(),
      AppColors.textMuted,
    );
    piece(
      Path()
        ..moveTo(20, 26)
        ..lineTo(18, 36)
        ..lineTo(25, 30.5)
        ..close(),
      AppColors.rewardGold,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PaperPlane oldDelegate) => false;
}
