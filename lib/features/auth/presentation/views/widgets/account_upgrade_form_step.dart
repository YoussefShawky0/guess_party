import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'account_upgrade_field.dart';
import 'account_upgrade_parts.dart';
import 'account_upgrade_steps.dart';
import 'account_upgrade_validators.dart';

/// Step 1 of "Secure your account": the name and the email to send the link to.
class AccountUpgradeFormStep extends StatelessWidget {
  const AccountUpgradeFormStep({
    super.key,
    required this.formKey,
    required this.nameController,
    required this.emailController,
    required this.loading,
    required this.autovalidate,
    required this.onSend,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController nameController;
  final TextEditingController emailController;
  final bool loading;
  final bool autovalidate;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountUpgradeTitle(l10n.secureHeroTitle),
        SizedBox(height: tokens.spacing.xs),
        AccountUpgradeBody(l10n.secureHeroBody),
        SizedBox(height: tokens.spacing.md),
        const AccountUpgradeBenefits(),
        SizedBox(height: tokens.spacing.md),
        AccountUpgradeCard(
          child: AutofillGroup(
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AccountUpgradeStepIndicator(step: 1),
                  SizedBox(height: tokens.spacing.lg),
                  AccountUpgradeField(
                    key: const Key('account-upgrade-name'),
                    controller: nameController,
                    label: l10n.secureNameLabel,
                    icon: Icons.person_outline,
                    enabled: !loading,
                    autovalidate: autovalidate,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.nickname],
                    validator: AccountUpgradeValidators.name(l10n),
                  ),
                  SizedBox(height: tokens.spacing.md),
                  AccountUpgradeField(
                    key: const Key('account-upgrade-email'),
                    controller: emailController,
                    label: l10n.secureEmailLabel,
                    icon: Icons.mail_outline,
                    enabled: !loading,
                    ltr: true,
                    autovalidate: autovalidate,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    onSubmitted: (_) => onSend(),
                    validator: AccountUpgradeValidators.email(l10n),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: tokens.spacing.md),
        GameButton(
          key: const Key('account-upgrade-send'),
          label: l10n.secureSendLink,
          isLoading: loading,
          onPressed: onSend,
        ),
      ],
    );
  }
}
