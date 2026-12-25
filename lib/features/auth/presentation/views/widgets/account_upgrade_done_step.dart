import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'account_upgrade_parts.dart';

/// The last screen: the account is secured.
class AccountUpgradeDoneStep extends StatelessWidget {
  const AccountUpgradeDoneStep({
    super.key,
    required this.email,
    required this.onDone,
  });

  /// Trimmed. Empty hides the line and the pill.
  final String email;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountUpgradeTitle(l10n.secureDoneTitle),
        if (email.isNotEmpty) ...[
          SizedBox(height: tokens.spacing.xs),
          AccountUpgradeBody(l10n.secureDoneBody),
          SizedBox(height: tokens.spacing.md),
          AccountUpgradeEmailPill(email: email),
        ],
        SizedBox(height: tokens.spacing.xl),
        GameButton(
          key: const Key('account-upgrade-done'),
          label: l10n.secureDoneButton,
          onPressed: onDone,
        ),
      ],
    );
  }
}
