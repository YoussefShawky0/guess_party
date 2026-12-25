import 'package:flutter/material.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'game_over_remove_ads_line.dart';

/// The bottom of the results: the [cards] the game earned, "Play again" for the
/// host, "Back to Home" and the "Remove ads" line.
class GameOverFooter extends StatelessWidget {
  const GameOverFooter({
    super.key,
    required this.cards,
    required this.canPlayAgain,
    required this.preparingRematch,
    required this.leaving,
    required this.onPlayAgain,
    required this.onHome,
    this.removeAdsStore,
    required this.onOpenStore,
  });

  final List<Widget> cards;
  final bool canPlayAgain;
  final bool preparingRematch;
  final bool leaving;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  /// Null hides the "Remove ads" line.
  final StoreService? removeAdsStore;
  final VoidCallback onOpenStore;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ...cards,
        if (canPlayAgain) ...[
          GameButton(
            key: const Key('game-over-play-again'),
            label: context.l10n.playAgain,
            // The spinner replaces the icon (not the label), as before the
            // redesign.
            icon: preparingRematch
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.replay_rounded),
            onPressed: leaving ? null : onPlayAgain,
          ),
          const SizedBox(height: 12),
        ],
        // One primary per screen: Home is secondary when the host has Play
        // Again.
        GameButton(
          key: const Key('game-over-home'),
          label: context.l10n.backToHome,
          icon: const Icon(Icons.home_rounded),
          variant: canPlayAgain
              ? GameButtonVariant.secondary
              : GameButtonVariant.primary,
          onPressed: onHome,
        ),
        if (removeAdsStore != null)
          GameOverRemoveAdsLine(store: removeAdsStore!, onOpen: onOpenStore),
      ],
    );
  }
}
