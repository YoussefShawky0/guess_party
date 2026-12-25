import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// "Same group as last time?": tap to fill the table, "Forget" to drop it.
class SavedGroupCard extends StatelessWidget {
  const SavedGroupCard({
    super.key,
    required this.names,
    required this.onUse,
    required this.onForget,
  });

  final List<String> names;
  final VoidCallback onUse;
  final VoidCallback onForget;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final separator = Localizations.localeOf(context).languageCode == 'ar'
        ? '، '
        : ', ';

    return Material(
      color: Color.alphaBlend(
        tokens.reward.gold.withValues(alpha: 0.14),
        colors.surface,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(tokens.radius.md),
        side: BorderSide(color: tokens.reward.gold, width: 2),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              key: const Key('saved-group-use'),
              onTap: onUse,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 64),
                child: Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    tokens.spacing.lg,
                    tokens.spacing.md,
                    tokens.spacing.sm,
                    tokens.spacing.md,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        l10n.sameGroupTitle,
                        style: Theme.of(context).textTheme.titleLarge!.copyWith(
                          fontSize: 16,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        names.join(separator),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: softText(context, color: colors.textSecondary),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Semantics(
            button: true,
            label: l10n.sameGroupForgetSemantics,
            excludeSemantics: true,
            onTap: onForget,
            child: TextButton(
              key: const Key('saved-group-forget'),
              onPressed: onForget,
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: colors.textMuted,
                textStyle: Theme.of(
                  context,
                ).textTheme.labelLarge!.copyWith(fontSize: 14),
              ),
              child: Text(l10n.sameGroupForget),
            ),
          ),
          SizedBox(width: tokens.spacing.xs),
        ],
      ),
    );
  }
}
