import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The player's secret on the round stage: the word, or "You are the
/// Imposter". Tapping hides it, so it can stay closed while the table talks.
///
/// The hidden face is built from nothing but the two hidden strings: it
/// cannot differ between the imposter and the others. The card always has the
/// same height, whatever the state or the length of the word.
class CharacterCard extends StatelessWidget {
  const CharacterCard({
    super.key,
    required this.isImposter,
    required this.word,
    required this.hidden,
    required this.onToggle,
    this.compact = false,
  });

  /// Base height before text scaling, and the smaller one used while the
  /// keyboard is open and every pixel counts.
  static const double _height = 84;
  static const double _compactHeight = 60;

  final bool isImposter;

  /// The word of the round; ignored for the imposter.
  final String word;
  final bool hidden;
  final VoidCallback onToggle;

  /// A shorter card, for when the keyboard leaves little room.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    if (hidden) {
      return _CardFace(
        color: AppColors.stageHidden,
        caption: l10n.roundTapToShow,
        title: l10n.roundCardHidden,
        compact: compact,
        onTap: onToggle,
      );
    }
    return _CardFace(
      color: isImposter ? AppColors.stageImposter : AppColors.stageInnocent,
      caption: isImposter ? l10n.roundYourRole : l10n.roundYourWord,
      title: isImposter ? l10n.youAreImposter : word,
      compact: compact,
      onTap: onToggle,
    );
  }
}

class _CardFace extends StatelessWidget {
  const _CardFace({
    required this.color,
    required this.caption,
    required this.title,
    required this.compact,
    required this.onTap,
  });

  final Color color;
  final String caption;
  final String title;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final textTheme = Theme.of(context).textTheme;
    final height = MediaQuery.textScalerOf(
      context,
    ).scale(compact ? CharacterCard._compactHeight : CharacterCard._height);
    return Semantics(
      button: true,
      label: '$caption. $title',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: color,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radius.md),
          side: const BorderSide(color: Colors.white38),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            height: height,
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: tokens.spacing.md,
                vertical: tokens.spacing.sm,
              ),
              child: Column(
                children: [
                  Text(
                    caption,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: textTheme.bodySmall?.copyWith(color: Colors.white70),
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) => Center(
                        // A long word wraps to two lines, then shrinks to
                        // fit, so the card never grows.
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(maxWidth: box.maxWidth),
                            child: Text(
                              title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: textTheme.headlineSmall?.copyWith(
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
