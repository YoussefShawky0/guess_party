import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';

/// A small chunky button for the end of a row. With a [width] the label scales
/// down to fit; without one the button is as wide as its label.
class SmallGameButton extends StatelessWidget {
  const SmallGameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.semanticLabel,
    this.width,
    this.isLoading = false,
    this.gold = false,
    this.primary = false,
  });

  final String label;
  final VoidCallback? onPressed;

  /// Spoken instead of [label] when the short label needs more context.
  final String? semanticLabel;
  final double? width;
  final bool isLoading;
  final bool gold;

  /// The brand blue instead of the quiet one, for the one button of a card.
  /// [gold] wins when both are set.
  final bool primary;

  static const double goldHorizontalPadding = 18;

  static TextStyle labelStyle(BuildContext context, {bool gold = false}) {
    final textTheme = Theme.of(context).textTheme;
    return (gold ? textTheme.headlineSmall! : textTheme.labelLarge!).copyWith(
      fontSize: 16,
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final disabled = onPressed == null && !isLoading;
    final (face, edge, on) = switch ((disabled, gold)) {
      (true, _) => (
        tokens.disabledFace,
        tokens.disabledEdge,
        tokens.disabledOn,
      ),
      (false, true) => (
        tokens.reward.gold,
        tokens.reward.edge,
        AppColors.textDark,
      ),
      _ when primary => (
        tokens.primaryFace,
        tokens.primaryEdge,
        tokens.primaryOn,
      ),
      _ => (tokens.secondaryFace, tokens.secondaryEdge, tokens.secondaryOn),
    };
    final onTap = isLoading ? null : onPressed;
    final tapSize = gold ? 48.0 : 44.0;
    final horizontalPadding = width != null
        ? 8.0
        : gold
        ? goldHorizontalPadding
        : 14.0;

    return Semantics(
      button: true,
      enabled: onTap != null,
      label: semanticLabel ?? label,
      excludeSemantics: true,
      onTap: onTap,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: tapSize, minWidth: tapSize),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              width: width,
              constraints: const BoxConstraints(minHeight: 40),
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              decoration: BoxDecoration(
                color: face,
                borderRadius: BorderRadius.circular(14),
                border: Border(bottom: BorderSide(color: edge, width: 4)),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: isLoading
                    ? SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: on,
                        ),
                      )
                    : FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: labelStyle(
                            context,
                            gold: gold,
                          ).copyWith(color: on),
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
