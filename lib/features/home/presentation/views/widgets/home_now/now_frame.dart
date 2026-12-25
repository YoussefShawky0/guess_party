import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/press_area.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The one slim strip of every "now" card: icon or avatar, a title, one light
/// line below, then an optional [progress] bar under the text only, and an
/// optional [trailing] widget (the Enter pill) at the end.
///
/// It sits on the scene, which is dark in both themes, so its colours are the
/// scene's. With [onTap] the whole strip is one button that presses in, and
/// [semanticLabel] is what a screen reader says. Without it only the text is
/// read, as one phrase, and [trailing] speaks for itself.
class NowFrame extends StatelessWidget {
  const NowFrame({
    super.key,
    required this.leading,
    required this.title,
    required this.body,
    required this.semanticLabel,
    this.leadingSize = 34,
    this.progress,
    this.trailing,
    this.onTap,
    this.semanticActions,
  });

  static const double radius = 16;

  final Widget leading;
  final String title;
  final String body;
  final String semanticLabel;

  /// 32 for the target, 34 for the cup and for avatars.
  final double leadingSize;

  /// A [NowProgress]; drawn under the text, not under the icon. A strip with a
  /// bar shows no light line: the bar says it.
  final Widget? progress;
  final Widget? trailing;
  final VoidCallback? onTap;

  /// Extra screen reader actions, for a card that has no button of its own.
  final Map<CustomSemanticsAction, VoidCallback>? semanticActions;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;
    // Big text gets more lines instead of dots; only a very long name is cut.
    final big = MediaQuery.textScalerOf(context).scale(10) > 13;

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          maxLines: big ? 4 : 2,
          overflow: TextOverflow.ellipsis,
          style: theme.titleLarge!.copyWith(
            color: CrewSceneColors.onGlass,
            fontSize: 15,
            height: 1.3,
          ),
        ),
        if (progress == null)
          Text(
            body,
            maxLines: big ? 5 : 3,
            overflow: TextOverflow.ellipsis,
            style: softText(
              context,
              size: 12,
              color: CrewSceneColors.onGlassMuted,
            ),
          )
        else ...[
          const SizedBox(height: 3),
          progress!,
        ],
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

    Widget card(bool pressed) => PressScale(
      pressed: pressed,
      scale: .97,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: CrewSceneColors.glass,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 12),
          // A strip that is a button keeps a 48 px tap target.
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: onTap == null ? 0 : 34),
            child: row,
          ),
        ),
      ),
    );

    if (onTap == null) return card(false);
    return Semantics(
      button: true,
      label: semanticLabel,
      customSemanticsActions: semanticActions,
      excludeSemantics: true,
      onTap: onTap,
      child: PressArea(
        onTap: onTap,
        focusColor: CrewSceneColors.onGlass,
        focusRadius: radius,
        builder: (_, pressed) => card(pressed),
      ),
    );
  }
}

/// The 9 px bar of a now card: gold on a dark track.
class NowProgress extends StatelessWidget {
  const NowProgress({super.key, required this.value});

  final double value;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: LinearProgressIndicator(
        value: value,
        minHeight: 9,
        borderRadius: BorderRadius.circular(9),
        color: GameTokens.of(context).reward.gold,
        backgroundColor: CrewSceneColors.track,
        stopIndicatorColor: Colors.transparent,
        trackGap: 0,
      ),
    );
  }
}
