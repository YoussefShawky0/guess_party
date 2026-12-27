import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/presentation/code_actions.dart';
import 'package:share_plus/share_plus.dart';

class FriendCodeCard extends StatelessWidget {
  const FriendCodeCard({super.key, required this.code});

  final String code;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final shape = BorderRadius.circular(18);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppColors.of(context);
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
            color: dark ? AppColors.textPrimary : colors.cardBg,
            borderRadius: shape,
            child: Semantics(
              button: true,
              hint: l10n.friendCodeCopy,
              child: InkWell(
                key: const Key('friend-code-copy'),
                borderRadius: shape,
                onTap: () => copyFriendCode(context, code),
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
                          color: dark ? AppColors.info : colors.textSecondary,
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
