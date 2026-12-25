import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';

/// The one frame of every "now" card: icon or avatar, a title, one line
/// below, and an optional [footer] across the full width.
///
/// With [onTap] the whole card is one button and [semanticLabel] is what a
/// screen reader says. Without it only the text is read, as one phrase, and
/// the buttons in [footer] speak for themselves.
class NowFrame extends StatelessWidget {
  const NowFrame({
    super.key,
    required this.leading,
    required this.title,
    required this.body,
    required this.semanticLabel,
    this.footer,
    this.onTap,
  });

  static const double leadingSize = 46;
  static const double radius = 22;

  final Widget leading;
  final String title;
  final String body;
  final String semanticLabel;
  final Widget? footer;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
      side: BorderSide(color: colors.cardBorder),
    );

    final head = Row(
      children: [
        SizedBox.square(
          dimension: leadingSize,
          child: Center(child: leading),
        ),
        SizedBox(width: tokens.spacing.md),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.titleLarge!.copyWith(
                  color: colors.textPrimary,
                  fontSize: 18,
                ),
              ),
              Text(
                body,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.labelLarge!.copyWith(
                  color: colors.textSecondary,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final padded = Padding(
      padding: EdgeInsetsDirectional.all(tokens.spacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          // One phrase for the text; the icon is decoration.
          if (onTap == null)
            Semantics(
              label: semanticLabel,
              child: ExcludeSemantics(child: head),
            )
          else
            head,
          if (footer != null) ...[SizedBox(height: tokens.spacing.md), footer!],
        ],
      ),
    );

    final card = Material(
      color: colors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null ? padded : InkWell(onTap: onTap, child: padded),
    );
    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: card,
    );
  }
}
