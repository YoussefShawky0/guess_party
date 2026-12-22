import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';

class RoomCodeCard extends StatelessWidget {
  final String roomCode;

  const RoomCodeCard({super.key, required this.roomCode});

  void _copyRoomCode(BuildContext context) {
    Clipboard.setData(ClipboardData(text: roomCode));
    // Room code copied silently
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    // One compact block: the list of players below needs the height more.
    return Container(
      padding: EdgeInsets.all(isTablet ? 24 : 12),
      decoration: BoxDecoration(
        color: AppColors.of(context).surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.3),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          Text(
            context.l10n.roomCode,
            style: TextStyle(
              fontSize: isTablet ? 20 : 15,
              color: AppColors.of(context).textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: isTablet ? 12 : 8),
          Container(
            padding: EdgeInsetsDirectional.only(
              start: isTablet ? 24 : 16,
              end: 4,
              top: isTablet ? 8 : 4,
              bottom: isTablet ? 8 : 4,
            ),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                // Balances the copy button so that the code stays centred.
                const SizedBox(width: 36),
                Expanded(
                  child: Semantics(
                    label: '${context.l10n.roomCode}: $roomCode',
                    excludeSemantics: true,
                    // Shrink rather than wrap: a code split across two lines
                    // ("3191 / 58") is easy to misread on narrow screens.
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        roomCode,
                        maxLines: 1,
                        softWrap: false,
                        style: TextStyle(
                          fontSize: isTablet ? 52 : 40,
                          height: 1.2,
                          fontWeight: FontWeight.bold,
                          letterSpacing: isTablet ? 12 : 8,
                          color: AppColors.primaryLight,
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => _copyRoomCode(context),
                  tooltip: context.l10n.copyCode,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: const Icon(
                    Icons.copy_rounded,
                    size: 22,
                    color: AppColors.primaryLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
