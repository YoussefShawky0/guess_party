import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/features/season/presentation/season_art.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

/// What the road pays at a step, for the words of the celebration.
const _coinsAt = {7: 12, 14: 12, 21: 12, 30: 150};

/// The moment a road prize or the legendary is won, in the look of the reward
/// celebration. Pops true for "use it", false for "later" and null when it is
/// dismissed: the last two only close it.
Future<bool?> showSeasonCelebration(
  BuildContext context, {
  required SeasonCelebration celebration,
  required String name,
  required String avatarId,
}) {
  final still = MediaQuery.disableAnimationsOf(context);
  return showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.of(context).surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
    ),
    sheetAnimationStyle: still ? AnimationStyle.noAnimation : null,
    builder: (_) => SeasonCelebrationSheet(
      celebration: celebration,
      name: name,
      avatarId: avatarId,
    ),
  );
}

class SeasonCelebrationSheet extends StatelessWidget {
  const SeasonCelebrationSheet({
    super.key,
    required this.celebration,
    required this.name,
    required this.avatarId,
  });

  final SeasonCelebration celebration;
  final String name;
  final String avatarId;

  static const double _face = 104;

  /// Whether the celebration offers to put the prize on at once.
  static bool offersUse(SeasonCelebration it) =>
      it.isLegendary || it.step == 20;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final step = celebration.step;
    final legendary = celebration.isLegendary;
    final coins = _coinsAt[step];
    final title = legendary
        ? l10n.seasonLegendaryEarned
        : coins != null
        ? l10n.seasonMilestoneCoins(coins)
        : step == 10
        ? l10n.seasonMilestoneGold
        : l10n.seasonMilestoneRoyal;
    final body = legendary
        ? l10n.seasonLegendaryEarnedBody
        : l10n.seasonMilestoneBody(step ?? 0);
    final useLabel = legendary ? l10n.seasonWearNow : l10n.framesUseIt;
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20 + PlayerAvatar.roomFor(_face, FrameId.laurel),
            20,
            24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: ExcludeSemantics(child: _picture(context, coins))),
              SizedBox(height: 5 + PlayerAvatar.roomFor(_face, FrameId.laurel)),
              Semantics(
                header: true,
                child: Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 25,
                    height: 1.3,
                    color: colors.textPrimary,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
                child: Text(
                  body,
                  textAlign: TextAlign.center,
                  style: seasonText(
                    context,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              if (offersUse(celebration)) ...[
                GameButton(
                  key: const Key('season-celebration-use'),
                  label: useLabel,
                  onPressed: () => Navigator.of(context).pop(true),
                ),
                TextButton(
                  key: const Key('season-celebration-later'),
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text(
                    l10n.later,
                    style: seasonText(
                      context,
                      size: 16,
                      weight: 600,
                      color: colors.textMuted,
                    ),
                  ),
                ),
              ] else
                GameButton(
                  key: const Key('season-celebration-ok'),
                  label: l10n.ok,
                  onPressed: () => Navigator.of(context).pop(false),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _picture(BuildContext context, int? coins) {
    if (celebration.isLegendary) {
      return ClipOval(
        child: Image.asset(
          AvatarCatalog.assetFor('a53'),
          width: _face,
          height: _face,
        ),
      );
    }
    if (coins != null) {
      return Image.asset(
        coins >= 100 ? SeasonArt.bag : SeasonArt.coin,
        width: _face,
        height: _face,
      );
    }
    if (celebration.step == 20) {
      return PlayerAvatar(
        name: name,
        size: _face,
        avatarId: avatarId,
        frameId: FrameId.royal,
      );
    }
    // The gold name colour: the player's own name, in it.
    return SizedBox(
      height: _face,
      child: Center(
        child: Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style:
              seasonText(
                context,
                size: 32,
                weight: 800,
                color: SeasonPalette.gold,
              ).copyWith(
                shadows: const [
                  Shadow(color: SeasonPalette.ink, blurRadius: 3),
                ],
              ),
        ),
      ),
    );
  }
}
