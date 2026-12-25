import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Rounded surface used for the benefits and the form, like the cards of the
/// cup screens.
class AccountUpgradeCard extends StatelessWidget {
  const AccountUpgradeCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Container(
      padding: EdgeInsetsDirectional.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: colors.cardBorder),
      ),
      child: child,
    );
  }
}

/// What stays with the account: three quiet columns, icon over text. No
/// frames, so they don't look like something to tap.
class AccountUpgradeBenefits extends StatelessWidget {
  const AccountUpgradeBenefits({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final items = [
      (Icons.emoji_events_outlined, l10n.secureKeepsStats),
      (Icons.groups_outlined, l10n.secureKeepsFriends),
      (Icons.smartphone, l10n.secureKeepsAccess),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final (icon, text) in items)
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.spacing.xs),
              child: Column(
                children: [
                  Icon(icon, size: 26, color: AppColors.primaryLight),
                  SizedBox(height: tokens.spacing.xs),
                  Text(
                    text,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// An email address in a pill. Always left-to-right, also in Arabic.
class AccountUpgradeEmailPill extends StatelessWidget {
  const AccountUpgradeEmailPill({super.key, required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Center(
      child: Container(
        key: const Key('account-upgrade-email-pill'),
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: tokens.spacing.lg,
          vertical: tokens.spacing.sm,
        ),
        decoration: BoxDecoration(
          color: colors.background,
          borderRadius: BorderRadius.circular(tokens.radius.pill),
          border: Border.all(color: colors.cardBorder),
        ),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Text(
            email,
            textAlign: TextAlign.center,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

/// The heading of a step. A screen-reader header.
class AccountUpgradeTitle extends StatelessWidget {
  const AccountUpgradeTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        color: AppColors.of(context).textPrimary,
      ),
    ),
  );
}

/// The explaining line under a step heading.
class AccountUpgradeBody extends StatelessWidget {
  const AccountUpgradeBody(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: AppColors.of(context).textSecondary,
      fontSize: 15,
      height: 1.35,
    ),
  );
}
