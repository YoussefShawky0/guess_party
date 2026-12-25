import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/notice_card.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Game Over, Online Mode: what this game did for the cup it was played for.
///
/// Empty (not even a gap) until there is something true to say: no cup, not a
/// member, no result yet, or a failed call.
class GameOverCupCard extends StatelessWidget {
  const GameOverCupCard({super.key, required this.cubit, required this.onOpen});

  final GameOverCupCubit cubit;

  /// Opens the cup; gets its id.
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<GameOverCupCubit, GameOverCupState>(
      bloc: cubit,
      builder: (context, state) {
        final roomCup = state.roomCup;
        final cup = roomCup?.cup;
        final result = roomCup?.result;
        // A member who is not in the cup would only meet "not found".
        if (roomCup == null ||
            cup == null ||
            !roomCup.isMember ||
            result == null) {
          return const SizedBox.shrink();
        }

        final l10n = context.l10n;
        final colors = AppColors.of(context);
        final counted = result.counted;
        final place = result.place;

        final textTheme = Theme.of(context).textTheme;
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: Semantics(
            button: true,
            child: NoticeCard(
              tapKey: const Key('game-over-cup-card'),
              borderColor: counted ? AppColors.goldMedal : colors.cardBorder,
              onTap: () => onOpen(cup.id),
              child: Row(
                children: [
                  const ExcludeSemantics(
                    child: FeatureIcon(GameFeature.cup, size: 28),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          isolate(cup.name),
                          style: textTheme.titleLarge?.copyWith(
                            color: colors.textPrimary,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        if (counted) ...[
                          Text(
                            key: const Key('game-over-cup-points'),
                            l10n.cupGameOverPoints(result.points),
                            style: softText(
                              context,
                              size: 14,
                              weight: 600,
                              color: colors.textSecondary,
                            ),
                          ),
                          if (place != null)
                            Text(
                              key: const Key('game-over-cup-place'),
                              l10n.cupGameOverNow(place),
                              style: softText(
                                context,
                                size: 14,
                                color: colors.textSecondary,
                              ),
                            ),
                        ] else ...[
                          Text(
                            key: const Key('game-over-cup-not-counted'),
                            l10n.cupGameOverNotCounted,
                            style: softText(
                              context,
                              size: 14,
                              weight: 600,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            l10n.cupGameOverWhy,
                            style: softText(
                              context,
                              size: 13,
                              color: colors.textMuted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: colors.textMuted),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
