import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/utils/validators.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'account_upgrade_field.dart';
import 'account_upgrade_parts.dart';

enum LoginMode { signIn, signUp, legacy }

/// The fields of the email sign-in page for the current [LoginMode].
class LoginFields extends StatelessWidget {
  const LoginFields({
    super.key,
    required this.mode,
    required this.enabled,
    required this.nameController,
    required this.identifierController,
    required this.passwordController,
    required this.onSubmitted,
  });

  final LoginMode mode;
  final bool enabled;
  final TextEditingController nameController;
  final TextEditingController identifierController;
  final TextEditingController passwordController;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final gap = SizedBox(height: GameTokens.of(context).spacing.md);
    final isSignUp = mode == LoginMode.signUp;
    final isLegacy = mode == LoginMode.legacy;
    return AccountUpgradeCard(
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isSignUp) ...[
              AccountUpgradeField(
                controller: nameController,
                label: l10n.displayName,
                icon: Icons.badge_outlined,
                enabled: enabled,
                gameFont: true,
                textInputAction: TextInputAction.next,
                textCapitalization: TextCapitalization.words,
                autofillHints: const [AutofillHints.nickname],
                validator: Validators.username,
              ),
              gap,
            ],
            AccountUpgradeField(
              controller: identifierController,
              label: isLegacy ? l10n.legacyUsername : l10n.email,
              icon: isLegacy ? Icons.person_outline : Icons.email_outlined,
              enabled: enabled,
              gameFont: true,
              ltr: true,
              keyboardType: isLegacy
                  ? TextInputType.text
                  : TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              autofillHints: isLegacy
                  ? const [AutofillHints.username]
                  : const [AutofillHints.email],
              validator: isLegacy
                  ? (value) =>
                        Validators.username(value, checkServerTerms: false)
                  : Validators.email,
            ),
            gap,
            AccountUpgradeField(
              controller: passwordController,
              label: l10n.password,
              icon: Icons.lock_outline,
              enabled: enabled,
              gameFont: true,
              ltr: true,
              obscureText: true,
              textInputAction: TextInputAction.done,
              autofillHints: [
                isSignUp ? AutofillHints.newPassword : AutofillHints.password,
              ],
              onSubmitted: (_) => onSubmitted(),
              validator: Validators.password,
            ),
          ],
        ),
      ),
    );
  }
}
