import 'package:flutter/material.dart';
import 'package:guess_party/features/season/presentation/widgets/coin_amount.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

/// The top row of the season pages: back button, an optional title and an
/// optional coin balance. [button] is the colour behind the back button and
/// the balance, [foreground] the colour of what is drawn on it.
class SeasonTopBar extends StatelessWidget {
  const SeasonTopBar({
    super.key,
    required this.button,
    required this.foreground,
    this.title,
    this.coins,
    this.onBack,
  });

  final Color button;
  final Color foreground;
  final String? title;
  final int? coins;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final balance = coins;
    return Padding(
      // The 40 px circle of the drawing sits 18 px from the edge.
      padding: const EdgeInsetsDirectional.only(start: 14, end: 18),
      child: Row(
        children: [
          // 48 px to hit, 40 px to see.
          SizedBox.square(
            dimension: 48,
            child: IconButton(
              key: const Key('season-back'),
              padding: EdgeInsets.zero,
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              onPressed: onBack ?? () => Navigator.maybePop(context),
              icon: Ink(
                width: 40,
                height: 40,
                decoration: ShapeDecoration(
                  color: button,
                  shape: const CircleBorder(),
                ),
                child: Icon(Icons.arrow_back, color: foreground, size: 20),
              ),
            ),
          ),
          Expanded(
            child: title == null
                ? const SizedBox.shrink()
                : Semantics(
                    header: true,
                    child: Text(
                      title!,
                      textAlign: TextAlign.center,
                      style: seasonText(
                        context,
                        size: 21,
                        weight: 800,
                        color: foreground,
                      ),
                    ),
                  ),
          ),
          if (balance == null)
            const SizedBox(width: 48)
          else
            Semantics(
              label: context.l10n.seasonCoinsBalance(balance),
              excludeSemantics: true,
              child: Container(
                key: const Key('season-balance'),
                constraints: const BoxConstraints(minHeight: 36),
                padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
                decoration: BoxDecoration(
                  color: button,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: CoinAmount(
                  balance,
                  color: foreground,
                  coin: 24,
                  fontSize: 17,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
