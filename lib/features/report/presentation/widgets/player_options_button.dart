import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The ⋮ of one player: a 48x48 target with the name in its label, and a
/// small badge so the target is easy to see.
class PlayerOptionsButton extends StatelessWidget {
  const PlayerOptionsButton({
    super.key,
    required this.name,
    required this.onPressed,
  });

  final String name;
  final VoidCallback onPressed;

  /// The least size of a touch target.
  static const double target = 48;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: context.l10n.playerOptionsLabel(isolate(name)),
      excludeSemantics: true,
      child: InkResponse(
        onTap: onPressed,
        radius: target / 2,
        child: SizedBox.square(
          dimension: target,
          child: Align(
            alignment: AlignmentDirectional.bottomStart,
            child: DecoratedBox(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.stageTalk,
              ),
              child: const SizedBox.square(
                dimension: 26,
                child: Icon(
                  Icons.more_vert_rounded,
                  size: 18,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
