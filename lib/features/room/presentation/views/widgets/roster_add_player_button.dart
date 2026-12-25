import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The outlined "Add player" button under the roster rows.
class RosterAddPlayerButton extends StatelessWidget {
  const RosterAddPlayerButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    final color = colors.textMuted;
    return Semantics(
      button: true,
      enabled: onPressed != null,
      label: context.l10n.rosterAddPlayer,
      excludeSemantics: true,
      onTap: onPressed,
      child: InkWell(
        key: const Key('roster-add-player'),
        onTap: onPressed,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        child: Container(
          constraints: const BoxConstraints(minHeight: 52),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(tokens.radius.md),
            border: Border.all(color: color.withValues(alpha: 0.6), width: 2),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.add_rounded, color: color),
              SizedBox(width: tokens.spacing.xs),
              Flexible(
                child: Text(
                  context.l10n.rosterAddPlayer,
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
