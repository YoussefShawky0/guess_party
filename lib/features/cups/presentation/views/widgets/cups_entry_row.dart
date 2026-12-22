import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The "Cups" row at the top of the Friends screen.
class CupsEntryRow extends StatelessWidget {
  const CupsEntryRow({super.key, required this.onOpen});

  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(tokens.radius.md),
      child: InkWell(
        key: const Key('friends-cups-entry'),
        borderRadius: BorderRadius.circular(tokens.radius.md),
        onTap: onOpen,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: EdgeInsets.symmetric(
            horizontal: tokens.spacing.lg,
            vertical: tokens.spacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.radius.md),
            border: Border.all(color: colors.cardBorder),
          ),
          child: Row(
            children: [
              const FaIcon(
                FontAwesomeIcons.trophy,
                size: 18,
                color: AppColors.goldMedal,
              ),
              SizedBox(width: tokens.spacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      l10n.cupsTitle,
                      style: TextStyle(
                        color: colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      l10n.cupsEntrySubtitle,
                      style: TextStyle(
                        color: colors.textSecondary,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              // Mirrors itself in Arabic.
              Icon(Icons.chevron_right, color: colors.textMuted),
            ],
          ),
        ),
      ),
    );
  }
}
