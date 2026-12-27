import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/flame_card.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The moment a reward is earned. Pops true for "use it", false for "later"
/// and null when it is dismissed: both of the last two only close it.
Future<bool?> showRewardCelebration(
  BuildContext context, {
  required RewardItem reward,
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
    builder: (_) =>
        RewardCelebrationSheet(reward: reward, name: name, avatarId: avatarId),
  );
}

class RewardCelebrationSheet extends StatelessWidget {
  const RewardCelebrationSheet({
    super.key,
    required this.reward,
    required this.name,
    required this.avatarId,
  });

  final RewardItem reward;
  final String name;

  /// The player's own face, which wears a frame that was just earned.
  final String avatarId;

  static const double _face = 104;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final flame = reward.id == RewardId.a49;
    final frame = flame ? FrameId.plain : FrameId.fromId(reward.id.name);
    final (title, body) = _words(l10n, flame, frame);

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
              Center(
                child: ExcludeSemantics(
                  child: PlayerAvatar(
                    key: const Key('reward-celebration-avatar'),
                    name: name,
                    size: _face,
                    avatarId: flame ? 'a49' : avatarId,
                    frameId: frame,
                  ),
                ),
              ),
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
                  style: softText(
                    context,
                    size: 16,
                    color: colors.textSecondary,
                  ),
                ),
              ),
              GameButton(
                key: const Key('reward-celebration-use'),
                label: flame ? l10n.framesFlameUse : l10n.framesUseIt,
                onPressed: () => Navigator.of(context).pop(true),
              ),
              TextButton(
                key: const Key('reward-celebration-later'),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(
                  l10n.later,
                  style: softText(
                    context,
                    size: 16,
                    weight: 600,
                    color: colors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  (String, String) _words(AppLocalizations l10n, bool flame, FrameId frame) {
    if (flame) {
      return (
        l10n.framesFlameEarnedTitle,
        l10n.framesFlameEarned(l10n.framesDays(flameDays)),
      );
    }
    return (
      l10n.framesEarnedTitle(l10n.frameName(frame)),
      frame == FrameId.moon ? l10n.framesEarnedMoon : l10n.framesEarnedLaurel,
    );
  }
}
