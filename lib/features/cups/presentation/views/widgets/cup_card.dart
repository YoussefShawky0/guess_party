import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

/// "Time left" or "Finished" for a cup. Shared by the list, the screen and the
/// picker.
String cupTimeText(BuildContext context, Duration endsIn) {
  final l10n = context.l10n;
  if (endsIn == Duration.zero) return l10n.cupFinished;
  return timeLeftText(l10n, TimeLeft.of(endsIn));
}

/// One cup in the Arena.
class CupCard extends StatelessWidget {
  const CupCard({super.key, required this.cup, required this.onOpen});

  final CupSummary cup;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;
    final radius = BorderRadius.circular(tokens.radius.md);
    final place = cup.place;
    final detailStyle = theme.labelLarge!.copyWith(
      color: colors.textSecondary,
      fontSize: 14,
    );

    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.sm),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: colors.cardBorder),
        ),
        child: Semantics(
          button: true,
          child: InkWell(
            key: Key('cup-card-${cup.id}'),
            borderRadius: radius,
            onTap: onOpen,
            child: Padding(
              padding: EdgeInsets.all(tokens.spacing.md),
              child: Row(
                children: [
                  const FeatureIcon(GameFeature.cup, size: 46),
                  SizedBox(width: tokens.spacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          cup.name,
                          style: theme.titleLarge!.copyWith(
                            color: colors.textPrimary,
                            fontSize: 18,
                          ),
                        ),
                        Wrap(
                          spacing: tokens.spacing.sm,
                          children: [
                            Text(
                              l10n.cupMembersCount(cup.members),
                              style: detailStyle,
                            ),
                            Text(
                              cupTimeText(context, cup.endsIn),
                              style: detailStyle,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (cup.champion || place != null) ...[
                    SizedBox(width: tokens.spacing.sm),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 96),
                      child: _CupStanding(cup: cup),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CupStanding extends StatelessWidget {
  const _CupStanding({required this.cup});

  final CupSummary cup;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;
    final gold = tokens.reward.gold;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.surfaceLight,
        borderRadius: BorderRadius.circular(tokens.radius.sm),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tokens.spacing.sm,
          vertical: tokens.spacing.xs,
        ),
        child: cup.champion
            ? Text(
                key: Key('cup-card-champion-${cup.id}'),
                l10n.cupChampion,
                textAlign: TextAlign.center,
                style: theme.labelLarge!.copyWith(color: gold, fontSize: 14),
              )
            : Semantics(
                label: '${l10n.cupYourPlace}: ${cup.place}',
                excludeSemantics: true,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      key: Key('cup-card-place-${cup.id}'),
                      '${cup.place}',
                      style: theme.headlineMedium!.copyWith(
                        color: gold,
                        fontSize: 28,
                        height: 1,
                      ),
                    ),
                    Text(
                      l10n.cupYourPlace,
                      textAlign: TextAlign.center,
                      style: theme.labelLarge!.copyWith(
                        color: Colors.white,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
