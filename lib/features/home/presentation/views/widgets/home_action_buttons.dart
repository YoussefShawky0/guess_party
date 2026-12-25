import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'settings/how_to_play_dialog.dart';

class HomeActionButtons extends StatelessWidget {
  const HomeActionButtons({super.key, required this.card});

  final Widget card;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameButton(
          label: l10n.homeOpenRoom,
          onPressed: () => context.push(AppRoutes.createRoom),
        ),
        SizedBox(height: tokens.spacing.md),
        GameButton(
          variant: GameButtonVariant.secondary,
          label: l10n.homeEnterCode,
          onPressed: () => context.push(AppRoutes.joinRoom),
        ),
        SizedBox(height: tokens.spacing.md),
        card,
        TextButton(
          key: const Key('home-how-to-play-button'),
          onPressed: () => showHowToPlayDialog(context: context),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.of(context).textSecondary,
            minimumSize: const Size(48, 48),
          ),
          child: Text(
            l10n.howToPlay,
            style: Theme.of(
              context,
            ).textTheme.labelLarge!.copyWith(fontSize: 15),
          ),
        ),
      ],
    );
  }
}
