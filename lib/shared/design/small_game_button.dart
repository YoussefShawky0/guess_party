import 'package:flutter/material.dart';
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
  });

  final String label;
  final VoidCallback? onPressed;

  /// Spoken instead of [label] when the short label needs more context.
  final String? semanticLabel;
  final double? width;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final disabled = onPressed == null && !isLoading;
    final face = disabled ? tokens.disabledFace : tokens.secondaryFace;
    final edge = disabled ? tokens.disabledEdge : tokens.secondaryEdge;
    final on = disabled ? tokens.disabledOn : tokens.secondaryOn;
    final onTap = isLoading ? null : onPressed;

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
          constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
          child: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              width: width,
              constraints: const BoxConstraints(minHeight: 40),
              padding: EdgeInsets.symmetric(horizontal: width == null ? 14 : 8),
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
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontSize: 16, color: on),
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
