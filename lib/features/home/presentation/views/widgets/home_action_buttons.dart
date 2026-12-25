import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// The bottom of Home, over the table: the "now" strip when there is one,
/// then "open a room" and "enter a code". It is the last thing above the tab
/// bar, so the buttons never move when the strip comes or goes.
///
/// The picture under it is dark in both themes, so this part wears the dark
/// theme whatever the app's.
class HomeActionButtons extends StatelessWidget {
  const HomeActionButtons({super.key, required this.card, this.link});

  final Widget card;

  /// A small link above the strip (how to play).
  final Widget? link;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Theme(
      data: AppTheme.darkTheme,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ?link,
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: card,
                ),
                GameButton(
                  label: l10n.homeOpenRoom,
                  fontSize: 22,
                  minHeight: 65,
                  onPressed: () => context.push(AppRoutes.createRoom),
                ),
                const SizedBox(height: 11),
                GameButton(
                  variant: GameButtonVariant.secondary,
                  label: l10n.homeEnterCode,
                  fontSize: 19,
                  minHeight: 50,
                  onPressed: () => context.push(AppRoutes.joinRoom),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
