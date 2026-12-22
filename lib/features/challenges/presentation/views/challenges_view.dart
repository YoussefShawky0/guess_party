import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/challenge_text.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'package:go_router/go_router.dart';

/// This week's three challenges. Needs a [ChallengesCubit] above it.
class ChallengesView extends StatelessWidget {
  const ChallengesView({super.key});

  Future<void> _refresh(BuildContext context) async {
    final cubit = context.read<ChallengesCubit>();
    await cubit.load();
    if (!context.mounted) return;
    // A failed refresh keeps what is on screen and says so once.
    final state = cubit.state;
    if (state.data != null && state.loadError != null) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.loadError!),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(context.l10n.challengesTitle),
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
      ),
      body: AnimatedGameBackground(
        child: BlocConsumer<ChallengesCubit, ChallengesState>(
          // Earned while looking at nothing else: say it, once.
          listenWhen: (previous, current) =>
              current.announcement != null &&
              current.announcement?.id != previous.announcement?.id,
          listener: (context, state) => ErrorSnackBar.showSuccess(
            context,
            context.l10n.challengesCompleted(state.announcement!.keys.length),
          ),
          builder: (context, state) {
            final data = state.data;
            if (data == null) {
              final code = state.loadError;
              if (code != null && !state.isLoading) {
                return ErrorScreen(
                  key: const Key('challenges-error'),
                  message: localizedErrorMessage(context.l10n, code),
                  onRetry: () => context.read<ChallengesCubit>().load(),
                );
              }
              return Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            return RefreshIndicator(
              onRefresh: () => _refresh(context),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: _Body(data: data),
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
  const _Body({required this.data});

  final WeeklyChallenges data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          key: const Key('challenges-time-left'),
          timeLeftText(l10n, data.timeLeft),
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textMuted, fontSize: 14),
        ),
        SizedBox(height: tokens.spacing.xs),
        Text(
          key: const Key('challenges-rule'),
          l10n.challengesRule,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textMuted, fontSize: 13),
        ),
        SizedBox(height: tokens.spacing.md),
        for (final challenge in data.challenges) ...[
          _ChallengeCard(challenge: challenge),
          SizedBox(height: tokens.spacing.md),
        ],
        _StreakCard(data: data),
        if (data.isPerfect) ...[
          SizedBox(height: tokens.spacing.md),
          _Card(
            key: const Key('challenges-perfect-week'),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _CardTitle(l10n.challengesPerfectWeek),
                SizedBox(height: tokens.spacing.xs),
                Text(
                  l10n.challengesNewOnSaturday,
                  style: TextStyle(color: colors.textSecondary, fontSize: 14),
                ),
              ],
            ),
          ),
        ],
        SizedBox(height: tokens.spacing.lg),
        GameButton(
          key: const Key('challenges-create-room'),
          label: l10n.challengesInviteFriends,
          size: GameButtonSize.md,
          onPressed: () => context.push(AppRoutes.createRoom),
        ),
      ],
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    return Container(
      padding: EdgeInsetsDirectional.all(tokens.spacing.lg),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.md),
        border: Border.all(color: colors.cardBorder),
      ),
      child: child,
    );
  }
}

class _CardTitle extends StatelessWidget {
  const _CardTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      color: AppColors.of(context).textPrimary,
      fontSize: 16,
      fontWeight: FontWeight.bold,
    ),
  );
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({required this.challenge});

  final WeeklyChallenge challenge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final earned = challenge.earned;
    final title = challengeTitle(l10n, challenge.key, challenge.target);

    return _Card(
      key: Key('challenge-card-${challenge.key.wireName}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CardTitle(title),
          SizedBox(height: tokens.spacing.sm),
          ClipRRect(
            borderRadius: BorderRadius.circular(tokens.radius.pill),
            child: LinearProgressIndicator(
              value: challenge.fraction,
              minHeight: 10,
              color: earned ? AppColors.success : AppColors.primaryLight,
              backgroundColor: colors.cardBorder,
            ),
          ),
          SizedBox(height: tokens.spacing.sm),
          if (earned)
            Row(
              key: Key('challenge-done-${challenge.key.wireName}'),
              children: [
                const FaIcon(
                  FontAwesomeIcons.circleCheck,
                  size: 16,
                  color: AppColors.success,
                ),
                SizedBox(width: tokens.spacing.sm),
                Flexible(
                  child: Text(
                    l10n.challengeDone,
                    style: const TextStyle(
                      color: AppColors.success,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            )
          else
            Text(
              key: Key('challenge-progress-${challenge.key.wireName}'),
              // A sentence ("2 of 5"), never "2/5": in Arabic the slash lets
              // the bidirectional algorithm swap the numbers.
              l10n.challengeProgressOf(challenge.progress, challenge.target),
              style: TextStyle(color: colors.textSecondary, fontSize: 14),
            ),
        ],
      ),
    );
  }
}

class _StreakCard extends StatelessWidget {
  const _StreakCard({required this.data});

  final WeeklyChallenges data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return _Card(
      key: const Key('challenges-streak-card'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const FaIcon(
                FontAwesomeIcons.fire,
                size: 16,
                color: AppColors.goldMedal,
              ),
              SizedBox(width: tokens.spacing.sm),
              Flexible(child: _CardTitle(l10n.challengesStreakTitle)),
            ],
          ),
          SizedBox(height: tokens.spacing.xs),
          Text(
            key: const Key('challenges-streak-value'),
            data.streak == 0
                ? l10n.challengesStreakNone
                : l10n.challengesStreakWeeks(data.streak),
            style: TextStyle(color: colors.textSecondary, fontSize: 15),
          ),
          SizedBox(height: tokens.spacing.xs),
          Text(
            key: const Key('challenges-streak-hint'),
            data.keepsStreak
                ? l10n.challengesStreakSafe
                : l10n.challengesKeepStreakHint,
            style: TextStyle(color: colors.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
