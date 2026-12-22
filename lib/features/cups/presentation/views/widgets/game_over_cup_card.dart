import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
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

        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: Semantics(
            button: true,
            child: Material(
              color: colors.surface,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                key: const Key('game-over-cup-card'),
                borderRadius: BorderRadius.circular(16),
                onTap: () => onOpen(cup.id),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsetsDirectional.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: (counted ? AppColors.goldMedal : colors.cardBorder)
                          .withValues(alpha: 0.7),
                    ),
                  ),
                  child: Row(
                    children: [
                      const FaIcon(
                        FontAwesomeIcons.trophy,
                        size: 20,
                        color: AppColors.goldMedal,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              l10n.cupGameOverTitle(isolate(cup.name)),
                              style: TextStyle(
                                color: colors.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            if (counted) ...[
                              Text(
                                key: const Key('game-over-cup-points'),
                                l10n.cupGameOverPoints(result.points),
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (place != null)
                                Text(
                                  key: const Key('game-over-cup-place'),
                                  l10n.cupGameOverNow(place),
                                  style: TextStyle(color: colors.textSecondary),
                                ),
                            ] else ...[
                              Text(
                                key: const Key('game-over-cup-not-counted'),
                                l10n.cupGameOverNotCounted,
                                style: TextStyle(
                                  color: colors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                l10n.cupGameOverWhy,
                                style: TextStyle(
                                  color: colors.textMuted,
                                  fontSize: 13,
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
            ),
          ),
        );
      },
    );
  }
}
