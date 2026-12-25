import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'package:share_plus/share_plus.dart';

/// `ABCD2345` -> `ABCD-2345`. Anything that is not 8 characters is left alone.
String formatFriendCode(String code) =>
    code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;

class FriendCodeCard extends StatelessWidget {
  const FriendCodeCard({super.key, required this.code});

  final String code;

  Future<void> _copy(BuildContext context) async {
    final message = context.l10n.friendCodeCopied;
    await Clipboard.setData(ClipboardData(text: formatFriendCode(code)));
    if (!context.mounted) return;
    ErrorSnackBar.showSuccess(context, message);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shape = BorderRadius.circular(18);
    return Row(
      key: const Key('friend-code-card'),
      children: [
        Image.asset(
          'assets/images/crew/tall_look.png',
          width: 46,
          height: 74,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Material(
            color: AppColors.textPrimary,
            borderRadius: shape,
            child: Semantics(
              button: true,
              hint: l10n.friendCodeCopy,
              child: InkWell(
                key: const Key('friend-code-copy'),
                borderRadius: shape,
                onTap: () => _copy(context),
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  child: Column(
                    children: [
                      Text(
                        l10n.friendsMyCodeTitle,
                        style: softText(
                          context,
                          size: 13,
                          color: AppColors.info,
                        ),
                      ),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            formatFriendCode(code),
                            key: const Key('friend-code-text'),
                            style: Theme.of(context).textTheme.headlineSmall!
                                .copyWith(
                                  color: AppColors.textDark,
                                  fontSize: 25,
                                  letterSpacing: 2,
                                ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class FriendCodeShareButton extends StatelessWidget {
  const FriendCodeShareButton({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => GameButton(
    key: const Key('friend-code-share'),
    label: context.l10n.friendCodeShare,
    variant: GameButtonVariant.reward,
    onPressed: () => SharePlus.instance.share(
      ShareParams(
        text: context.l10n.friendCodeShareMessage(formatFriendCode(code)),
      ),
    ),
  );
}
