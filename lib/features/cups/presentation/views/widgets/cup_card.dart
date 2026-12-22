import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/l10n/l10n.dart';

/// "Time left" or "Finished" for a cup. Shared by the list, the screen and the
/// picker.
String cupTimeText(BuildContext context, Duration endsIn) {
  final l10n = context.l10n;
  if (endsIn == Duration.zero) return l10n.cupFinished;
  return timeLeftText(l10n, TimeLeft.of(endsIn));
}

/// One cup in "my cups": name, size, time left and where I stand.
class CupCard extends StatelessWidget {
  const CupCard({super.key, required this.cup, required this.onOpen});

  final CupSummary cup;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return Padding(
      padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.sm),
      child: Material(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        child: InkWell(
          key: Key('cup-card-${cup.id}'),
          borderRadius: BorderRadius.circular(tokens.radius.md),
          onTap: onOpen,
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: EdgeInsetsDirectional.symmetric(
              horizontal: tokens.spacing.md,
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
                        cup.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      // Separate lines of text: numbers never share a string.
                      Wrap(
                        spacing: tokens.spacing.sm,
                        children: [
                          _small(context, l10n.cupMembersCount(cup.members)),
                          _small(context, l10n.cupGamesCount(cup.games)),
                          _small(context, cupTimeText(context, cup.endsIn)),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: tokens.spacing.sm),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 96),
                  child: _standing(context),
                ),
                // Mirrors itself in Arabic.
                Icon(Icons.chevron_right, color: colors.textMuted),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _standing(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    if (cup.champion) {
      return Text(
        l10n.cupChampion,
        key: Key('cup-card-champion-${cup.id}'),
        textAlign: TextAlign.end,
        style: const TextStyle(
          color: AppColors.goldMedal,
          fontSize: 14,
          fontWeight: FontWeight.bold,
        ),
      );
    }
    final place = cup.place;
    if (place == null) return const SizedBox.shrink();
    return Text(
      l10n.cupPlace(place),
      key: Key('cup-card-place-${cup.id}'),
      textAlign: TextAlign.end,
      style: TextStyle(
        color: colors.textPrimary,
        fontSize: 14,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _small(BuildContext context, String text) => Text(
    text,
    style: TextStyle(color: AppColors.of(context).textSecondary, fontSize: 13),
  );
}
