import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/l10n/l10n.dart';

/// A small "Remove ads" line under the Game Over buttons. It shows only while
/// the product is on offer and not owned or pending, and the player can hide
/// it for the rest of the app session.
class GameOverRemoveAdsLine extends StatefulWidget {
  const GameOverRemoveAdsLine({
    super.key,
    required this.store,
    required this.onOpen,
  });

  final StoreService store;
  final VoidCallback onOpen;

  /// Hidden for good until the app restarts.
  static bool dismissedThisSession = false;

  @visibleForTesting
  static void resetSession() => dismissedThisSession = false;

  @override
  State<GameOverRemoveAdsLine> createState() => _GameOverRemoveAdsLineState();
}

class _GameOverRemoveAdsLineState extends State<GameOverRemoveAdsLine> {
  static bool _onOffer(StoreSnapshot snapshot) =>
      snapshot.offers.containsKey(StoreProduct.removeAds) &&
      !snapshot.noAds &&
      !snapshot.pending.contains(StoreProduct.removeAds) &&
      snapshot.buying == null;

  @override
  Widget build(BuildContext context) {
    if (GameOverRemoveAdsLine.dismissedThisSession) {
      return const SizedBox.shrink();
    }
    return StreamBuilder<StoreSnapshot>(
      stream: widget.store.changes,
      initialData: widget.store.current,
      builder: (context, async) {
        final snapshot = async.data ?? widget.store.current;
        if (!_onOffer(snapshot)) return const SizedBox.shrink();
        final colors = AppColors.of(context);
        return Row(
          key: const Key('game-over-remove-ads'),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: InkWell(
                key: const Key('game-over-remove-ads-open'),
                borderRadius: BorderRadius.circular(8),
                onTap: widget.onOpen,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 40),
                  child: Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: 8,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.block_rounded,
                          size: 16,
                          color: colors.textSecondary,
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            context.l10n.removeAdsLine,
                            style:
                                softText(
                                  context,
                                  size: 14,
                                  color: colors.textSecondary,
                                ).copyWith(
                                  decoration: TextDecoration.underline,
                                  decorationColor: colors.textSecondary,
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            IconButton(
              key: const Key('game-over-remove-ads-hide'),
              tooltip: context.l10n.removeAdsLineHide,
              iconSize: 18,
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              color: colors.textMuted,
              icon: const Icon(Icons.close),
              onPressed: () {
                GameOverRemoveAdsLine.dismissedThisSession = true;
                setState(() {});
              },
            ),
          ],
        );
      },
    );
  }
}
