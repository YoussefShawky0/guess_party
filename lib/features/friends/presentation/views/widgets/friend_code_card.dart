import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:share_plus/share_plus.dart';

/// `ABCD2345` -> `ABCD-2345`. Anything that is not 8 characters is left alone.
String formatFriendCode(String code) =>
    code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;

/// My friend code, large and always left-to-right (also in Arabic), with copy
/// and share buttons.
class FriendCodeCard extends StatelessWidget {
  const FriendCodeCard({super.key, required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final message = context.l10n.friendCodeCopied;
    await Clipboard.setData(ClipboardData(text: formatFriendCode(code)));
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _share(BuildContext context) {
    SharePlus.instance.share(
      ShareParams(
        text: context.l10n.friendCodeShareMessage(formatFriendCode(code)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return Container(
      key: const Key('friend-code-card'),
      padding: EdgeInsetsDirectional.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.friendsMyCodeTitle,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: tokens.spacing.xs),
          Text(
            l10n.friendsMyCodeHelp,
            style: TextStyle(color: colors.textMuted, fontSize: 14),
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
                        key: const Key('friend-code-text'),
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 3,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                key: const Key('friend-code-copy'),
                tooltip: l10n.friendCodeCopy,
                icon: const Icon(Icons.copy_rounded),
                color: colors.textSecondary,
                onPressed: () => _copy(context),
              ),
              IconButton(
                key: const Key('friend-code-share'),
                tooltip: l10n.friendCodeShare,
                icon: const Icon(Icons.ios_share_rounded),
                color: colors.textSecondary,
                onPressed: () => _share(context),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
