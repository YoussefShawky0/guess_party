import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';

/// The round back button, and for a rematch its title, over the scene.
class CreateRoomTopBar extends StatelessWidget {
  const CreateRoomTopBar({
    super.key,
    required this.title,
    required this.onBack,
  });

  final String? title;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final text = title;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox.square(
          dimension: 44,
          child: IconButton(
            key: const Key('page-header-back'),
            padding: EdgeInsets.zero,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: onBack,
            icon: Ink(
              width: 40,
              height: 40,
              decoration: ShapeDecoration(
                color: CrewSceneColors.table.withValues(alpha: .8),
                shape: const CircleBorder(),
              ),
              child: const Icon(
                Icons.arrow_back_rounded,
                color: AppColors.textPrimary,
                size: 20,
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        if (text != null)
          Semantics(
            header: true,
            child: Text(
              text,
              style: Theme.of(context).textTheme.titleLarge!.copyWith(
                fontSize: 19,
                color: AppColors.textPrimary,
                shadows: const [Shadow(blurRadius: 6, color: Colors.black54)],
              ),
            ),
          )
        else
          Semantics(
            header: true,
            label: l10n.createRoom,
            child: const SizedBox(width: 1, height: 44),
          ),
      ],
    );
  }
}
