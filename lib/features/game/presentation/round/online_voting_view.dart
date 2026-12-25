import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/game/presentation/round/online_skip_confirm.dart';
import 'package:guess_party/features/game/presentation/round/online_waiting_note.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/game/presentation/round/round_faces.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/features/game/presentation/round/suspect_grid.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Online voting. The voter picks a suspect, then confirms. After the vote
/// the screen only shows how many have voted: no votes, no counts per player.
///
/// Key it by round id: the pick and the "sending" lock belong to one round.
class OnlineVotingView extends StatefulWidget {
  const OnlineVotingView({
    super.key,
    required this.round,
    required this.players,
    required this.currentPlayer,
    required this.nonFatalMessageId,
    required this.isHost,
    required this.isFinalizingVoting,
    required this.wordCard,
    required this.onVote,
    required this.onSkipVoting,
    required this.onShowResults,
    required this.onTimeUp,
    required this.onLeave,
  });

  final RoundInfo round;
  final List<Player> players;

  /// Null while the room has not told us who we are.
  final Player? currentPlayer;

  /// Changes whenever the game reports a failure: the vote did not go through.
  final int nonFatalMessageId;
  final bool isHost;
  final bool isFinalizingVoting;
  final Widget wordCard;
  final ValueChanged<String> onVote;
  final VoidCallback onSkipVoting;
  final VoidCallback onShowResults;
  final VoidCallback onTimeUp;
  final VoidCallback onLeave;

  @override
  State<OnlineVotingView> createState() => _OnlineVotingViewState();
}

class _OnlineVotingViewState extends State<OnlineVotingView> {
  String? _selectedId;
  bool _sending = false;

  @override
  void didUpdateWidget(OnlineVotingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // The vote failed: let the voter try again.
    if (oldWidget.nonFatalMessageId != widget.nonFatalMessageId) {
      _sending = false;
    }
  }

  /// Everyone but the voter.
  List<Player> get _candidates => [
    for (final player in widget.players)
      if (widget.currentPlayer != null && player.id != widget.currentPlayer!.id)
        player,
  ];

  void _confirm(String votedId) {
    // Set before anything else: two taps in one frame must send one vote.
    if (_sending) return;
    setState(() => _sending = true);
    widget.onVote(votedId);
  }

  Future<void> _skip() async {
    final l10n = context.l10n;
    final confirmed = await confirmOnlineSkip(
      context,
      title: l10n.skipVoting,
      message: l10n.skipVotingConfirmation,
    );
    if (!mounted || !confirmed) return;
    widget.onSkipVoting();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final round = widget.round;
    final me = widget.currentPlayer;
    final hasVoted = me != null && round.playerVotes.containsKey(me.id);
    final allVoted = round.allRequiredVotesSubmitted;
    final selected = _candidates
        .where((player) => player.id == _selectedId)
        .firstOrNull;
    final picking = me != null && !hasVoted && !allVoted;

    return RoundLayout(
      stage: RoundStage(
        color: AppColors.stageVote,
        title: l10n.votingPhase,
        onLeave: widget.onLeave,
        trailing: RoundCountdown(
          phaseEndTime: round.phaseEndTime,
          onTimeUp: widget.onTimeUp,
          onSecond: (seconds) => playTickIfDue(context, seconds),
          builder: (context, seconds) =>
              RoundTimerPill(remainingSeconds: seconds),
        ),
        child: widget.wordCard,
      ),
      body: _body(context, picking: picking, hasVoted: hasVoted, me: me),
      action: _action(context, picking: picking, selected: selected),
    );
  }

  Widget _body(
    BuildContext context, {
    required bool picking,
    required bool hasVoted,
    required Player? me,
  }) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final textTheme = Theme.of(context).textTheme;
    final colors = AppColors.of(context);
    final round = widget.round;

    if (me == null) {
      return OnlineWaitingNote(text: l10n.syncingPlayerInfoHelp);
    }
    if (picking) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.roundWhoSuspect,
            textAlign: TextAlign.center,
            style: textTheme.titleLarge?.copyWith(color: colors.textPrimary),
          ),
          SizedBox(height: spacing.lg),
          SuspectGrid(
            candidates: _candidates,
            selectedId: _selectedId,
            onSelect: _sending
                ? null
                : (id) => setState(() => _selectedId = id),
          ),
        ],
      );
    }

    final allVoted = round.allRequiredVotesSubmitted;
    final progress = round.requiredVoteCount <= 0
        ? 0.0
        : (round.submittedVoteCount / round.requiredVoteCount).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          allVoted ? l10n.roundAllVoted : l10n.voteSubmittedWaiting,
          textAlign: TextAlign.center,
          style: textTheme.titleLarge?.copyWith(color: colors.textPrimary),
        ),
        if (allVoted) ...[
          SizedBox(height: spacing.sm),
          Text(
            l10n.roundAllVotedHelp,
            textAlign: TextAlign.center,
            style: softText(context, size: 14, color: colors.textSecondary),
          ),
        ],
        SizedBox(height: spacing.lg),
        Text(
          l10n.roundVotedCount(
            round.submittedVoteCount,
            round.requiredVoteCount,
          ),
          textAlign: TextAlign.center,
          style: softText(context, size: 14, color: colors.textSecondary),
        ),
        SizedBox(height: spacing.sm),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: progress, minHeight: 8),
        ),
        if (allVoted && !widget.isHost) ...[
          SizedBox(height: spacing.lg),
          OnlineWaitingNote(text: l10n.allVotesWaitingHost),
        ],
        SizedBox(height: spacing.lg),
        RoundFaces(players: widget.players),
      ],
    );
  }

  Widget? _action(
    BuildContext context, {
    required bool picking,
    required Player? selected,
  }) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final skip = widget.isHost
        ? TextButton(
            key: const Key('online-host-skip-control'),
            onPressed: _skip,
            child: Text(l10n.roundSkipVoting),
          )
        : null;

    if (widget.round.allRequiredVotesSubmitted) {
      if (!widget.isHost) return null;
      return GameButton(
        key: const Key('voting-show-results'),
        label: widget.isFinalizingVoting
            ? l10n.finalizingResults
            : l10n.roundShowResult,
        onPressed: widget.isFinalizingVoting ? null : widget.onShowResults,
      );
    }
    if (!picking) return skip;

    final voted = selected;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GameButton(
          key: const Key('online-confirm-vote'),
          label: voted == null
              ? l10n.roundPickSuspect
              : l10n.roundConfirmVote(voted.username),
          isLoading: _sending,
          onPressed: voted == null ? null : () => _confirm(voted.id),
        ),
        if (skip != null) ...[SizedBox(height: spacing.xs), skip],
      ],
    );
  }
}
