import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_card.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'arena_section_status.dart';

class ArenaCups extends StatelessWidget {
  const ArenaCups({
    super.key,
    required this.state,
    required this.onRetry,
    required this.onOpen,
    required this.onCreate,
    required this.onJoin,
  });

  final CupsState state;
  final VoidCallback onRetry;
  final ValueChanged<String> onOpen;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;
    final actions = _CupActions(onCreate: onCreate, onJoin: onJoin);
    final data = state.data;

    if (data == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ArenaSectionStatus(
            error: state.isLoading ? null : state.loadError,
            errorKey: const Key('cups-error'),
            loadingKey: const Key('cups-loading'),
            onRetry: onRetry,
          ),
          SizedBox(height: tokens.spacing.sm),
          actions,
        ],
      );
    }

    if (data.isEmpty) {
      return Container(
        key: const Key('cups-empty'),
        padding: EdgeInsets.all(tokens.spacing.lg),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(tokens.radius.lg),
          border: Border.all(color: colors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: FeatureIcon(GameFeature.cup, size: 64)),
            SizedBox(height: tokens.spacing.sm),
            Text(
              l10n.cupsHookTitle,
              textAlign: TextAlign.center,
              style: theme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 20,
              ),
            ),
            Text(
              l10n.cupsHookBody,
              textAlign: TextAlign.center,
              style: theme.labelLarge!.copyWith(
                color: colors.textSecondary,
                fontSize: 15,
              ),
            ),
            SizedBox(height: tokens.spacing.lg),
            actions,
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final cup in data.running)
          CupCard(cup: cup, onOpen: () => onOpen(cup.id)),
        actions,
        if (data.finished.isNotEmpty) ...[
          SizedBox(height: tokens.spacing.lg),
          Semantics(
            header: true,
            child: Text(
              l10n.cupsFinishedTitle,
              style: theme.titleLarge!.copyWith(
                color: colors.textPrimary,
                fontSize: 20,
              ),
            ),
          ),
          SizedBox(height: tokens.spacing.sm),
          for (final cup in data.finished)
            CupCard(cup: cup, onOpen: () => onOpen(cup.id)),
        ],
      ],
    );
  }
}

class _CupActions extends StatelessWidget {
  const _CupActions({required this.onCreate, required this.onJoin});

  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final l10n = context.l10n;
    final create = GameButton(
      key: const Key('cups-create'),
      label: l10n.cupsCreateButton,
      size: GameButtonSize.md,
      onPressed: onCreate,
    );
    final join = GameButton(
      key: const Key('cups-join'),
      label: l10n.cupsJoinButton,
      size: GameButtonSize.md,
      variant: GameButtonVariant.secondary,
      onPressed: onJoin,
    );
    final style = Theme.of(
      context,
    ).textTheme.labelLarge!.copyWith(fontSize: 16, height: 1.15);

    double labelWidth(String label) => TextPainter.computeWidth(
      text: TextSpan(text: label, style: style),
      textDirection: Directionality.of(context),
      textScaler: MediaQuery.textScalerOf(context),
      locale: Localizations.localeOf(context),
    );

    final gap = tokens.spacing.sm;
    return LayoutBuilder(
      builder: (context, constraints) {
        final labelSpace =
            (constraints.maxWidth - gap) / 2 - tokens.spacing.xl * 2;
        if (labelWidth(create.label) <= labelSpace &&
            labelWidth(join.label) <= labelSpace) {
          return Row(
            children: [
              Expanded(child: create),
              SizedBox(width: gap),
              Expanded(child: join),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            create,
            SizedBox(height: gap),
            join,
          ],
        );
      },
    );
  }
}
