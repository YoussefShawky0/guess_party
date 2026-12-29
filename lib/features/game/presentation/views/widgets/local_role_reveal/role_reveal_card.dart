import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/reveal_card_frame.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/scratch_card.dart';
import 'package:guess_party/shared/design/word_picture.dart';

/// Reveal step: the face of the playing card. The player's name sits on top;
/// the role (imposter, or the character to describe) is under a scratch
/// window that fills the rest of the card.
class RoleRevealCard extends StatelessWidget {
  final Player player;
  final bool isImposter;
  final Character character;
  final bool isTablet;

  /// Called once the player has scratched enough to see the role.
  final VoidCallback? onScratched;

  /// Whether the cover is gone. Until then the card must not hint at the
  /// role, so the border stays neutral.
  final bool isScratched;

  const RoleRevealCard({
    super.key,
    required this.player,
    required this.isImposter,
    required this.character,
    required this.isTablet,
    this.onScratched,
    this.isScratched = false,
    this.frameId = FrameId.plain,
  });

  /// Around the player's face in the name strip. The card padding already
  /// holds the frame; only the gap to the name grows.
  final FrameId frameId;

  Color get _accent => isImposter ? AppColors.error : AppColors.success;

  /// Role text: the tint colours are too pale to read on the light card.
  Color _roleText(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? _accent
      : (isImposter ? AppColors.imposterCardBg : AppColors.stageInnocent);

  @override
  Widget build(BuildContext context) {
    final pad = isTablet ? 24.0 : 16.0;

    // The window takes all the space under the name, so its size (and the
    // cover's) is the same whatever the role says.
    return RevealCardFrame(
      face: AppColors.of(context).surface,
      edge: AppColors.buttonDisabledEdge,
      borderColor: isScratched ? _accent.withValues(alpha: 0.7) : null,
      child: Padding(
        padding: EdgeInsets.all(pad),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _nameStrip(context),
            SizedBox(height: pad),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: _accent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: ScratchCard(
                  key: const Key('role-scratch'),
                  coverLabel: context.l10n.scratchToReveal,
                  onRevealed: onScratched,
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: ScaleDownToFit(
                      child: isImposter
                          ? _imposterSecret(context)
                          : _characterSecret(context),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _nameStrip(BuildContext context) {
    final size = isTablet ? 40.0 : 32.0;
    return Row(
      children: [
        PlayerAvatar(
          name: player.username,
          size: size,
          avatarId: AvatarCatalog.resolve(player.avatarId, seed: player.userId),
          frameId: frameId,
        ),
        SizedBox(width: 10 + PlayerAvatar.roomFor(size, frameId)),
        Expanded(
          child: Text(
            player.username,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppColors.of(context).textPrimary,
            ),
          ),
        ),
      ],
    );
  }

  /// Innocent: the character is what they must remember, so it is the
  /// biggest thing on the card.
  Widget _characterSecret(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${context.l10n.youAreThe} ${context.l10n.innocentUpper}',
          textAlign: TextAlign.center,
          style: textTheme.titleMedium?.copyWith(color: _roleText(context)),
        ),
        SizedBox(height: isTablet ? 20 : 12),
        WordPicture(
          wordId: character.id,
          category: character.category,
          emoji: character.emoji,
          pictureSize: isTablet ? 190 : 152,
          emojiSize: isTablet ? 96 : 76,
        ),
        SizedBox(height: isTablet ? 16 : 10),
        Text(
          character.displayName(Localizations.localeOf(context).languageCode),
          textAlign: TextAlign.center,
          style: (isTablet ? textTheme.displaySmall : textTheme.headlineLarge)
              ?.copyWith(color: AppColors.of(context).textPrimary),
        ),
      ],
    );
  }

  /// Imposter: the role itself is the news.
  Widget _imposterSecret(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: EdgeInsets.all(isTablet ? 26 : 20),
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.18),
            shape: BoxShape.circle,
          ),
          child: FeatureIcon(GameFeature.mask, size: isTablet ? 72 : 60),
        ),
        SizedBox(height: isTablet ? 20 : 16),
        Text(
          '${context.l10n.youAreThe} ${context.l10n.imposterUpper}',
          textAlign: TextAlign.center,
          style: (isTablet ? textTheme.displaySmall : textTheme.headlineLarge)
              ?.copyWith(color: _roleText(context)),
        ),
        const SizedBox(height: 10),
        Text(
          context.l10n.blendIn,
          textAlign: TextAlign.center,
          style: textTheme.bodyLarge?.copyWith(
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ],
    );
  }
}
