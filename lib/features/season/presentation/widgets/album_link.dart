import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

/// "Season album" as a row of a friend's page. Hidden while seasons are not
/// available, so a server without them shows nothing new.
class AlbumLink extends StatelessWidget {
  const AlbumLink({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final season = context.read<SeasonCubit?>();
    if (season == null) return const SizedBox.shrink();
    final colors = AppColors.of(context);
    final label = context.l10n.seasonAlbumTitle;
    return BlocBuilder<SeasonCubit, SeasonState>(
      bloc: season,
      buildWhen: (before, now) => before.isAvailable != now.isAvailable,
      builder: (context, state) => !state.isAvailable
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Semantics(
                button: true,
                label: label,
                excludeSemantics: true,
                onTap: onTap,
                child: Material(
                  key: const Key('friend-album-link'),
                  color: colors.surface,
                  borderRadius: BorderRadius.circular(20),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: onTap,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 52),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                label,
                                style: seasonText(
                                  context,
                                  size: 16.5,
                                  weight: 700,
                                  color: colors.textPrimary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: colors.textSecondary,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }
}
