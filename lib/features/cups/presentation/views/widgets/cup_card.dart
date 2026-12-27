import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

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
    final radius = BorderRadius.circular(20);
    final place = cup.place;
    // One line of text; the comma is the one of the language. The time is
    // isolated so its digits cannot reorder the sentence.
    final comma = Localizations.localeOf(context).languageCode == 'ar'
        ? '، '
        : ', ';
    final detail =
        '${l10n.cupMembersCount(cup.members)}$comma'
        '\u2068${cupTimeText(context, cup.endsIn)}\u2069';

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 10),
      child: Material(
        color: colors.surface,
        borderRadius: radius,
        child: Semantics(
          button: true,
          child: InkWell(
            key: Key('cup-card-${cup.id}'),
            borderRadius: radius,
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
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
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.titleLarge!.copyWith(
                            color: colors.textPrimary,
                            fontSize: 17,
                            height: 1.3,
                          ),
                        ),
                        Text(
                          detail,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: softText(
                            context,
                            size: 13,
                            color: colors.textSecondary,
                          ),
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
    // Gold is too pale to read on the light card.
    final gold = Theme.of(context).brightness == Brightness.dark
        ? tokens.reward.gold
        : AppColors.of(context).textPrimary;

    if (cup.champion) {
      return Text(
        key: Key('cup-card-champion-${cup.id}'),
        l10n.cupChampion,
        textAlign: TextAlign.center,
        style: theme.labelLarge!.copyWith(color: gold, fontSize: 14),
      );
    }
    return Semantics(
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
              fontSize: 24,
              height: 1,
            ),
          ),
          Text(
            l10n.cupYourPlace,
            textAlign: TextAlign.center,
            style: softText(
              context,
              size: 12,
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
