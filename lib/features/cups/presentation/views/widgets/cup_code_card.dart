import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_code_card.dart'
    show formatFriendCode;
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// The cup's code, large and always left-to-right (also in Arabic), with copy
/// and share buttons. Cup codes look and read like friend codes.
class CupCodeCard extends StatelessWidget {
  const CupCodeCard({
    super.key,
    required this.cupName,
    required this.code,
    this.share = shareText,
  });

  final String cupName;
  final String code;
  final ShareText share;

  Future<void> _copy(BuildContext context) async {
    final message = context.l10n.friendCodeCopied;
    await Clipboard.setData(ClipboardData(text: formatFriendCode(code)));
    if (!context.mounted) return;
    ErrorSnackBar.showSuccess(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return Container(
      key: const Key('cup-code-card'),
      padding: EdgeInsetsDirectional.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: AppColors.textPrimary,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.cardBorder.withValues(alpha: .35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.cupCodeTitle,
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              color: AppColors.textDark,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: tokens.spacing.xs),
          Text(
            l10n.cupCodeHelp,
            style: softText(context, size: 13, color: AppColors.info),
          ),
          SizedBox(height: tokens.spacing.md),
          Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SelectableText(
                        formatFriendCode(code),
                        key: const Key('cup-code-text'),
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          color: AppColors.textDark,
                          fontSize: 25,
                          fontVariations: const [FontVariation('wght', 800)],
                          letterSpacing: 2,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const Key('cup-code-copy'),
                tooltip: l10n.cupCodeCopy,
                icon: const Icon(Icons.copy_rounded),
                color: AppColors.info,
                onPressed: () => _copy(context),
              ),
              IconButton(
                key: const Key('cup-code-share'),
                tooltip: l10n.cupCodeShare,
                icon: const Icon(Icons.ios_share_rounded),
                color: AppColors.info,
                onPressed: () => share(
                  l10n.cupShareCode(
                    isolate(cupName),
                    isolateLtr(formatFriendCode(code)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
