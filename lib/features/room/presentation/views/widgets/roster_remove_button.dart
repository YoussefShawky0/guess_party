import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// The round close button at the end of a roster row.
class RosterRemoveButton extends StatelessWidget {
  const RosterRemoveButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
  });

  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        enabled: onPressed != null,
        label: tooltip,
        excludeSemantics: true,
        onTap: onPressed,
        child: InkResponse(
          onTap: onPressed,
          radius: 24,
          child: SizedBox(
            width: 48,
            height: 48,
            child: Icon(
              Icons.close_rounded,
              size: 22,
              color: onPressed == null
                  ? colors.textSecondary.withValues(alpha: 0.35)
                  : colors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}
