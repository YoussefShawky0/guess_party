import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'account_upgrade_field.dart';
import 'account_upgrade_parts.dart';
import 'account_upgrade_steps.dart';
import 'account_upgrade_validators.dart';

/// Step 2 of "Secure your account": check the inbox (or, when the email is
/// already confirmed, only choose the password).
class AccountUpgradePasswordStep extends StatelessWidget {
  const AccountUpgradePasswordStep({
    super.key,
    required this.formKey,
    required this.passwordController,
    required this.email,
    required this.verified,
    required this.loading,
    required this.obscure,
    required this.autovalidate,
    required this.onToggleObscure,
    required this.onFinish,
    required this.onChangeEmail,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController passwordController;
  final String email;

  /// The email is already confirmed: only the password is missing.
  final bool verified;
  final bool loading;
  final bool obscure;
  final bool autovalidate;
  final VoidCallback onToggleObscure;
  final VoidCallback onFinish;
  final VoidCallback onChangeEmail;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountUpgradeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AccountUpgradeStepIndicator(step: 2),
              SizedBox(height: tokens.spacing.lg),
              AccountUpgradeTitle(
                verified
                    ? l10n.secureChoosePasswordTitle
                    : l10n.secureCheckInboxTitle,
              ),
              SizedBox(height: tokens.spacing.xs),
              AccountUpgradeBody(
                verified
                    ? l10n.secureChoosePasswordBody
                    : l10n.secureCheckInboxBody,
              ),
              SizedBox(height: tokens.spacing.sm),
              AccountUpgradeEmailPill(email: email),
              if (!verified) ...[
                SizedBox(height: tokens.spacing.sm),
                AccountUpgradeBody(l10n.secureCheckInboxNext),
              ],
              SizedBox(height: tokens.spacing.lg),
              AutofillGroup(
                child: Form(
                  key: formKey,
                  child: AccountUpgradeField(
                    key: const Key('account-upgrade-password'),
                    controller: passwordController,
                    label: l10n.securePasswordLabel,
                    icon: Icons.lock_outline,
                    enabled: !loading,
                    ltr: true,
                    obscureText: obscure,
                    autovalidate: autovalidate,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    helperText: l10n.securePasswordHint,
                    onSubmitted: (_) => onFinish(),
                    validator: AccountUpgradeValidators.password(l10n),
                    suffix: IconButton(
                      key: const Key('account-upgrade-toggle-password'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: obscure
                          ? l10n.secureShowPassword
                          : l10n.secureHidePassword,
                      icon: Icon(
                        obscure ? Icons.visibility : Icons.visibility_off,
                        color: colors.textMuted,
                      ),
                      onPressed: loading ? null : onToggleObscure,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: tokens.spacing.md),
        GameButton(
          key: const Key('account-upgrade-finish'),
          label: l10n.secureFinish,
          isLoading: loading,
          onPressed: onFinish,
        ),
        if (!verified) ...[
          SizedBox(height: tokens.spacing.xs),
          Center(
            child: TextButton(
              key: const Key('account-upgrade-change-email'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: colors.textSecondary,
                textStyle: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 16),
              ),
              onPressed: loading ? null : onChangeEmail,
              child: Text(l10n.secureChangeEmail, textAlign: TextAlign.center),
            ),
          ),
        ],
      ],
    );
  }
}
