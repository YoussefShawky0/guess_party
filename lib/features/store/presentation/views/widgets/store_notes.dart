import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// "Test store: no real money". Only a test store shows it.
class StoreTestBanner extends StatelessWidget {
  const StoreTestBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    return Container(
      key: const Key('store-test-banner'),
      padding: EdgeInsets.all(tokens.spacing.md),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: AppColors.warning),
      ),
      child: Row(
        children: [
          const Icon(Icons.science_outlined, color: AppColors.warning),
          SizedBox(width: tokens.spacing.md),
          Expanded(
            child: Text(
              context.l10n.storeTestBanner,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 15,
                color: AppColors.of(context).textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The store cannot be reached but something is known (owned items): one
/// line and a retry above the list.
class StoreUnavailableNote extends StatelessWidget {
  const StoreUnavailableNote({
    super.key,
    required this.restoring,
    required this.onRetry,
  });

  final bool restoring;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      key: const Key('store-unavailable-note'),
      children: [
        Text(
          context.l10n.storeUnavailable,
          textAlign: TextAlign.center,
          style: softText(context, size: 14),
        ),
        TextButton(
          key: const Key('store-try-again'),
          onPressed: restoring ? null : onRetry,
          style: TextButton.styleFrom(minimumSize: const Size(88, 44)),
          child: Text(context.l10n.storeTryAgain),
        ),
      ],
    );
  }
}

/// Nothing to sell and nothing known: the whole body says so, with a retry
/// that is the same call as "Restore purchases".
class StoreUnavailableBody extends StatelessWidget {
  const StoreUnavailableBody({
    super.key,
    required this.restoring,
    required this.onRetry,
    required this.showTestBanner,
  });

  final bool restoring;
  final VoidCallback onRetry;
  final bool showTestBanner;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    return Padding(
      padding: EdgeInsets.all(tokens.spacing.xl),
      child: Column(
        key: const Key('store-unavailable'),
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(Icons.storefront_outlined, size: 48, color: colors.textMuted),
          SizedBox(height: tokens.spacing.md),
          Text(
            context.l10n.storeUnavailable,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 18,
              color: colors.textPrimary,
            ),
          ),
          SizedBox(height: tokens.spacing.lg),
          GameButton(
            key: const Key('store-try-again'),
            label: context.l10n.storeTryAgain,
            size: GameButtonSize.md,
            isLoading: restoring,
            onPressed: onRetry,
          ),
          if (showTestBanner) ...[
            SizedBox(height: tokens.spacing.xl),
            const StoreTestBanner(),
          ],
        ],
      ),
    );
  }
}
