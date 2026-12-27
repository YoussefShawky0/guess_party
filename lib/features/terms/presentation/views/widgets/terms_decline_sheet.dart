import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

enum DeclineChoice { back, signOut, deleteAccount }

/// What "I don't agree" offers. Without an account there is nothing to sign
/// out of or delete, and the text does not mention one.
Future<DeclineChoice?> showTermsDeclineSheet(
  BuildContext context, {
  required bool hasAccount,
}) => showModalBottomSheet<DeclineChoice>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: AppColors.of(context).surface,
  barrierColor: const Color(0xB8040A14),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
  ),
  builder: (_) => _DeclineSheet(hasAccount: hasAccount),
);

class _DeclineSheet extends StatelessWidget {
  const _DeclineSheet({required this.hasAccount});

  final bool hasAccount;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final danger = dark
        ? AppColors.imposterCardIcon
        : AppColors.settingsDangerLight;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ExcludeSemantics(
              child: Image.asset(
                'assets/images/crew/box_look.png',
                height: 120,
              ),
            ),
            Semantics(
              header: true,
              child: Text(
                l10n.rulesDeclineTitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineMedium!.copyWith(
                  color: colors.textPrimary,
                  fontSize: 25,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              child: Text(
                hasAccount
                    ? l10n.rulesDeclineBodyAccount
                    : l10n.rulesDeclineBodyGuest,
                textAlign: TextAlign.center,
                style: softText(
                  context,
                  size: 16,
                  color: colors.textSecondary,
                ).copyWith(height: 1.5),
              ),
            ),
            GameButton(
              key: const Key('terms-decline-back'),
              label: l10n.rulesBackToRules,
              onPressed: () => Navigator.pop(context, DeclineChoice.back),
            ),
            if (hasAccount) ...[
              const SizedBox(height: 10),
              GameButton(
                key: const Key('terms-decline-sign-out'),
                label: l10n.rulesSignOut,
                variant: GameButtonVariant.secondary,
                onPressed: () => Navigator.pop(context, DeclineChoice.signOut),
              ),
              const SizedBox(height: 4),
              TextButton(
                key: const Key('terms-decline-delete'),
                style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: () =>
                    Navigator.pop(context, DeclineChoice.deleteAccount),
                child: Text(
                  l10n.rulesDeleteMyAccount,
                  textAlign: TextAlign.center,
                  style: softText(
                    context,
                    size: 16,
                    weight: 600,
                    color: danger,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
