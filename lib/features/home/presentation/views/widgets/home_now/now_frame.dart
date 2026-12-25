import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The one frame of every "now" card: icon or avatar, a title, one light line
/// below, then an optional [progress] bar under the text only, and an
/// optional [trailing] widget (the Enter pill) at the end.
///
/// With [onTap] the whole card is one button and [semanticLabel] is what a
/// screen reader says. Without it only the text is read, as one phrase, and
/// [trailing] speaks for itself.
class NowFrame extends StatelessWidget {
  const NowFrame({
    super.key,
    required this.leading,
    required this.title,
    required this.body,
    required this.semanticLabel,
    this.leadingSize = 46,
    this.progress,
    this.trailing,
    this.onTap,
    this.semanticActions,
  });

  static const double radius = 20;

  final Widget leading;
  final String title;
  final String body;
  final String semanticLabel;

  /// 44 for the target, 46 for the cup and for avatars.
  final double leadingSize;

  /// A [NowProgress]; drawn under the text, not under the icon.
  final Widget? progress;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Extra screen reader actions, for a card that has no button of its own.
  final Map<CustomSemanticsAction, VoidCallback>? semanticActions;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: theme.titleLarge!.copyWith(
            color: colors.textPrimary,
            fontSize: 17,
            height: 1.3,
          ),
        ),
        Text(
          body,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
          style: softText(context, size: 13, color: colors.textSecondary),
        ),
        if (progress != null) ...[const SizedBox(height: 7), progress!],
      ],
    );

    final icon = SizedBox.square(
      dimension: leadingSize,
      child: Center(child: leading),
    );
    final gap = SizedBox(width: tokens.spacing.md);

    // One phrase for icon and text; the trailing button stays outside it.
    final Widget row = Row(
      children: [
        if (onTap == null)
          Expanded(
            child: Semantics(
              container: true,
              label: semanticLabel,
              customSemanticsActions: semanticActions,
              excludeSemantics: true,
              child: Row(
                children: [
                  icon,
                  gap,
                  Expanded(child: text),
                ],
              ),
            ),
          )
        else ...[
          icon,
          gap,
          Expanded(child: text),
        ],
        if (trailing != null) ...[gap, trailing!],
      ],
    );

    final padded = Padding(
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
      child: row,
    );

    final card = Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(radius),
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? padded : InkWell(onTap: onTap, child: padded),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: semanticLabel,
      customSemanticsActions: semanticActions,
      excludeSemantics: true,
      onTap: onTap,
      child: card,
    );
  }
}

/// The 9 px bar of a now card: gold on the page colour.
class NowProgress extends StatelessWidget {
  const NowProgress({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ExcludeSemantics(
      child: LinearProgressIndicator(
        value: value,
        minHeight: 9,
        borderRadius: BorderRadius.circular(9),
        color: GameTokens.of(context).reward.gold,
        // A dark track in both themes: the page colour, or a deep blue.
        backgroundColor: dark
            ? AppColors.of(context).background
            : AppColors.buttonPrimaryEdge,
        stopIndicatorColor: Colors.transparent,
        trackGap: 0,
      ),
    );
  }
}
