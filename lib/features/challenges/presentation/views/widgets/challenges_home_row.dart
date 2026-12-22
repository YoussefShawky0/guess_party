import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// The compact "Weekly challenges, 1 of 3, 2 days left" row on Home.
///
/// Empty while there is no data or the last load failed: Home looks exactly
/// as it did before challenges existed. It also says "Challenge complete!"
/// when Home was the first to hear about a new one.
class ChallengesHomeRow extends StatelessWidget {
  const ChallengesHomeRow({
    super.key,
    required this.cubit,
    required this.onOpen,
  });

  final ChallengesCubit cubit;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ChallengesCubit, ChallengesState>(
      bloc: cubit,
      listenWhen: (previous, current) =>
          current.announcement != null &&
          current.announcement?.id != previous.announcement?.id,
      listener: (context, state) => ErrorSnackBar.showSuccess(
        context,
        context.l10n.challengesCompleted(state.announcement!.keys.length),
      ),
      builder: (context, state) {
        final data = state.dataIfCurrent;
        if (data == null) return const SizedBox.shrink();

        final l10n = context.l10n;
        final colors = AppColors.of(context);
        final tokens = GameTokens.of(context);
        // Isolated, so digits inside cannot reorder the sentence around them.
        final timeLeft = '\u2068${timeLeftText(l10n, data.timeLeft)}\u2069';

        return Padding(
          padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.lg),
          child: Material(
            color: colors.surface,
            borderRadius: BorderRadius.circular(tokens.radius.md),
            child: InkWell(
              key: const Key('home-challenges-row'),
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
                            l10n.challengesTitle,
                            style: TextStyle(
                              color: colors.textPrimary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            key: const Key('home-challenges-summary'),
                            l10n.challengesRowSummary(
                              data.earnedCount,
                              data.total,
                              timeLeft,
                            ),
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
          ),
        );
      },
    );
  }
}
