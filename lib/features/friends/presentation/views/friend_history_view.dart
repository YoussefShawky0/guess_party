import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_history_widgets.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// What I did with one friend. Needs a [FriendHistoryCubit] above it.
class FriendHistoryView extends StatefulWidget {
  /// The signed-in player, for their column. The name shown is always "You".
  final String myUserId;
  final String? myAvatarId;

  const FriendHistoryView({super.key, required this.myUserId, this.myAvatarId});

  @override
  State<FriendHistoryView> createState() => _FriendHistoryViewState();
}

class _FriendHistoryViewState extends State<FriendHistoryView> {
  Future<void> _refresh() async {
    final cubit = context.read<FriendHistoryCubit>();
    await cubit.load();
    if (!mounted) return;
    // A failed refresh keeps what is on screen and says so once.
    final state = cubit.state;
    if (state.history != null && state.loadError != null) {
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
      context.go(AppRoutes.friends);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(context.l10n.friendHistoryTitle),
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
      ),
      body: AnimatedGameBackground(
        child: BlocBuilder<FriendHistoryCubit, FriendHistoryState>(
          builder: (context, state) {
            final history = state.history;
            if (history == null) {
              final code = state.loadError;
              if (code != null && !state.isLoading) {
                final unavailable = code == AppErrorCode.notFriends;
                return ErrorScreen(
                  key: unavailable
                      ? const Key('friend-history-unavailable')
                      : const Key('friend-history-error'),
                  message: unavailable
                      ? context.l10n.friendHistoryUnavailable
                      : localizedErrorMessage(context.l10n, code),
                  onRetry: unavailable
                      ? null
                      : () => context.read<FriendHistoryCubit>().load(),
                  onGoBack: unavailable ? _goBack : null,
                );
              }
              return Center(
                child: CircularProgressIndicator(color: AppColors.primary),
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
                      child: _HistoryBody(
                        history: history,
                        me: FriendPerson(
                          userId: widget.myUserId,
                          displayName: context.l10n.friendHistoryYou,
                          avatarId: widget.myAvatarId,
                        ),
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

class _HistoryBody extends StatelessWidget {
  const _HistoryBody({required this.history, required this.me});

  final FriendHistory history;
  final FriendPerson me;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final friend = history.friend;

    void createRoom() => context.push(AppRoutes.createRoom);

    if (history.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          HistoryColumns(me: me, friend: friend),
          SizedBox(height: tokens.spacing.xl),
          HistoryEmpty(
            title: l10n.friendHistoryEmptyTitle,
            buttonLabel: l10n.friendHistoryCreateRoom,
            onPressed: createRoom,
          ),
        ],
      );
    }

    final latest = history.recent.first;
    final byHigherScore = history.comparableGames >= 3;
    final title = byHigherScore
        ? l10n.friendHistoryHigherScoreTitle
        : history.games == 1
        ? l10n.friendHistoryFirstGameTitle
        : l10n.friendHistoryLatestGameTitle;
    final int? mine = byHigherScore
        ? history.aheadMe
        : (latest.comparable ? latest.myScore : null);
    final int? theirs = byHigherScore
        ? history.aheadFriend
        : (latest.comparable ? latest.friendScore : null);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        HistoryCard(
          key: const Key('friend-history-headline'),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.of(context).textSecondary,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              SizedBox(height: tokens.spacing.md),
              HistoryColumns(
                me: me,
                friend: friend,
                myNumber: mine,
                friendNumber: theirs,
              ),
              SizedBox(height: tokens.spacing.md),
              if (!byHigherScore)
                HistoryGameFacts(game: latest)
              else if (history.level > 0)
                HistoryMutedText(
                  key: const Key('friend-history-tied'),
                  l10n.friendHistoryTiedGames(history.level),
                ),
            ],
          ),
        ),
        if (history.friendImposterRounds > 0) ...[
          SizedBox(height: tokens.spacing.md),
          HistoryCard(
            key: const Key('friend-history-identified'),
            child: Text(
              // Isolated so a name in the other script cannot reorder the
              // sentence around it.
              l10n.friendHistoryIdentified(
                '\u2068${friend.displayName}\u2069',
                history.identified,
                history.friendImposterRounds,
              ),
              style: TextStyle(
                color: AppColors.of(context).textPrimary,
                fontSize: 15,
              ),
            ),
          ),
        ],
        SizedBox(height: tokens.spacing.md),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: HistoryStat(
                  key: const Key('friend-history-games'),
                  value: history.games,
                  label: l10n.friendHistoryGamesTogether,
                ),
              ),
              SizedBox(width: tokens.spacing.md),
              Expanded(
                child: HistoryStat(
                  key: const Key('friend-history-rounds'),
                  value: history.rounds,
                  label: l10n.friendHistoryRoundsTogether,
                ),
              ),
            ],
          ),
        ),
        if (history.games > 1) ...[
          SizedBox(height: tokens.spacing.xl),
          Text(
            l10n.friendHistoryRecentTitle,
            style: TextStyle(
              color: AppColors.of(context).textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          SizedBox(height: tokens.spacing.sm),
          for (final game in history.recent)
            HistoryRecentRow(game: game, me: me, friend: friend),
        ],
        SizedBox(height: tokens.spacing.lg),
        GameButton(
          key: const Key('friend-history-play'),
          label: l10n.friendHistoryPlayAgain,
          size: GameButtonSize.md,
          onPressed: createRoom,
        ),
      ],
    );
  }
}
