import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_card.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_code_card.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_standing_row.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_code_card.dart'
    show formatFriendCode;
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// One cup: time left, standings, code, how it works, leave.
/// Needs a [CupCubit] above it.
class CupView extends StatefulWidget {
  const CupView({super.key, this.share = shareText});

  /// Where the standings and the code go. Replaced in tests.
  final ShareText share;

  @override
  State<CupView> createState() => _CupViewState();
}

class _CupViewState extends State<CupView> {
  CupCubit get _cubit => context.read<CupCubit>();

  Future<void> _refresh() async {
    final cubit = _cubit;
    await cubit.load();
    if (!mounted) return;
    // A failed refresh keeps what is on screen and says so once.
    final state = cubit.state;
    if (state.cup != null && state.loadError != null) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.loadError!),
      );
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.arena);
    }
  }

  Future<void> _leave(CupDetail cup) async {
    final l10n = context.l10n;
    final cubit = _cubit;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).surface,
        title: Text(
          l10n.cupLeaveTitle(isolate(cup.name)),
          style: TextStyle(color: AppColors.of(dialogContext).textPrimary),
        ),
        content: Text(
          l10n.cupLeaveBody,
          style: TextStyle(color: AppColors.of(dialogContext).textSecondary),
        ),
        actions: [
          TextButton(
            key: const Key('cup-leave-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.cancel),
          ),
          TextButton(
            key: const Key('cup-leave-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(dialogContext.l10n.leave),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final AppErrorCode? error = await cubit.leave();
    if (!mounted) return;
    if (error != null) {
      // Pressing twice is not a failure worth a message.
      if (error != AppErrorCode.duplicateAction) {
        ErrorSnackBar.show(context, localizedErrorMessage(l10n, error));
      }
      return;
    }
    ErrorSnackBar.showSuccess(context, l10n.cupLeftNotice);
    _goBack();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(context.l10n.cupsTitle),
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
      ),
      body: AnimatedGameBackground(
        child: BlocBuilder<CupCubit, CupState>(
          builder: (context, state) {
            final cup = state.cup;
            if (cup == null) {
              final code = state.loadError;
              if (code != null && !state.isLoading) {
                return ErrorScreen(
                  key: const Key('cup-error'),
                  message: localizedErrorMessage(context.l10n, code),
                  onRetry: () => context.read<CupCubit>().load(),
                  onGoBack: _goBack,
                );
              }
              return Center(
                child: CircularProgressIndicator(
                  key: const Key('cup-loading'),
                  color: AppColors.primary,
                ),
              );
            }
            return RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: _Body(
                        cup: cup,
                        isLeaving: state.isLeaving,
                        share: widget.share,
                        onLeave: () => _leave(cup),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({
    required this.cup,
    required this.isLeaving,
    required this.share,
    required this.onLeave,
  });

  final CupDetail cup;
  final bool isLeaving;
  final ShareText share;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final champions = cup.champions;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          cup.name,
          key: const Key('cup-name'),
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: tokens.spacing.xs),
        Text(
          cupTimeText(context, cup.endsIn),
          key: const Key('cup-time-left'),
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textMuted, fontSize: 14),
        ),
        Text(
          l10n.cupGamesCount(cup.games),
          key: const Key('cup-games'),
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textMuted, fontSize: 14),
        ),
        SizedBox(height: tokens.spacing.md),
        if (cup.isFinished) ...[
          champions.isEmpty
              ? _Card(
                  key: const Key('cup-no-champion'),
                  child: Text(
                    l10n.cupNoChampion,
                    style: TextStyle(color: colors.textSecondary, fontSize: 14),
                  ),
                )
              : _Card(
                  key: const Key('cup-champions'),
                  highlight: true,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.cupChampionsTitle(champions.length),
                        style: const TextStyle(
                          color: AppColors.goldMedal,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: tokens.spacing.xs),
                      for (final champion in champions)
                        Text(
                          memberName(l10n, champion),
                          key: Key('cup-champion-${champion.id}'),
                          style: TextStyle(
                            color: colors.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                    ],
                  ),
                ),
          SizedBox(height: tokens.spacing.md),
        ],
        Text(
          l10n.cupStandingsTitle,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        SizedBox(height: tokens.spacing.sm),
        for (final member in cup.members) CupStandingRow(member: member),
        // A finished cup cannot be joined any more.
        if (!cup.isFinished) ...[
          SizedBox(height: tokens.spacing.sm),
          CupCodeCard(cupName: cup.name, code: cup.code, share: share),
        ],
        SizedBox(height: tokens.spacing.md),
        GameButton(
          key: const Key('cup-share-standings'),
          label: l10n.cupShareStandings,
          size: GameButtonSize.md,
          variant: GameButtonVariant.secondary,
          onPressed: () => share(
            standingsMessage(
              l10n,
              cup,
              formattedCode: formatFriendCode(cup.code),
            ),
          ),
        ),
        SizedBox(height: tokens.spacing.lg),
        _Card(
          key: const Key('cup-how-it-works'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.cupHowTitle,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              for (final text in [
                l10n.cupHowGames,
                l10n.cupHowPoints,
                l10n.cupHowBest,
                l10n.cupHowChampion,
                l10n.cupHowEnds,
              ])
                Padding(
                  padding: EdgeInsetsDirectional.only(top: tokens.spacing.sm),
                  child: Text(
                    text,
                    style: TextStyle(color: colors.textSecondary, fontSize: 14),
                  ),
                ),
            ],
          ),
        ),
        SizedBox(height: tokens.spacing.lg),
        GameButton(
          key: const Key('cup-leave'),
          label: l10n.cupLeaveButton,
          size: GameButtonSize.md,
          variant: GameButtonVariant.secondary,
          isLoading: isLeaving,
          onPressed: isLeaving ? null : onLeave,
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.child, this.highlight = false});

  final Widget child;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Container(
      padding: EdgeInsetsDirectional.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(
          color: highlight
              ? AppColors.goldMedal.withValues(alpha: 0.7)
              : colors.cardBorder,
        ),
      ),
      child: child,
    );
  }
}
