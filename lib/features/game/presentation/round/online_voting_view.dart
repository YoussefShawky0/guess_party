import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/game/presentation/round/online_skip_confirm.dart';
import 'package:guess_party/features/game/presentation/round/online_waiting_note.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/features/game/presentation/round/suspect_grid.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/crew_row.dart';
import 'package:guess_party/features/game/presentation/round/vote_confirm_slot.dart';
import 'package:guess_party/features/game/presentation/round/vote_instruction.dart';
import 'package:guess_party/features/game/presentation/round/voter_faces.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Online voting. The voter picks a suspect, then confirms. After the vote
/// the screen shows how many are awaited and who has voted, never for whom.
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
        title: context.l10n.votingPhase,
        step: 3,
        onLeave: widget.onLeave,
        trailing: RoundCountdown(
          phaseEndTime: round.phaseEndTime,
          onTimeUp: widget.onTimeUp,
          onSecond: (seconds) => playTickIfDue(context, seconds),
          builder: (context, seconds) =>
              RoundTimerPill(remainingSeconds: seconds),
        ),
        child: _stage(context, showMessage: me != null && !picking),
      ),
      body: _body(context, picking: picking, hasVoted: hasVoted, me: me),
      action: _action(context, picking: picking, selected: selected),
    );
  }

  /// After the vote the word card stays under the message, so the voter can
  /// still look at their word while they wait.
  Widget _stage(BuildContext context, {required bool showMessage}) {
    if (!showMessage) return widget.wordCard;
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final allVoted = widget.round.allRequiredVotesSubmitted;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      children: [
        Text(
          allVoted ? l10n.roundAllVoted : l10n.voteSentTitle,
          textAlign: TextAlign.center,
          style: textTheme.headlineSmall?.copyWith(color: Colors.white),
        ),
        SizedBox(height: spacing.xs),
        Text(
          allVoted ? l10n.roundAllVotedHelp : l10n.voteSentHelp,
          textAlign: TextAlign.center,
        ),
        SizedBox(height: spacing.md),
        widget.wordCard,
      ],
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
    final colors = AppColors.of(context);
    final round = widget.round;

    if (me == null) {
      return OnlineWaitingNote(text: l10n.syncingPlayerInfoHelp);
    }
    if (picking) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          VoteInstruction(picked: _selectedId != null),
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
    // A player who is offline is not waited for: the server's counts say how
    // many are left, not the faces.
    final waiting = math.max(
      0,
      round.requiredVoteCount - round.submittedVoteCount,
    );
    final ids = round.voterIds;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!allVoted)
          Text(
            l10n.voteWaitingFor(waiting),
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(color: colors.textPrimary),
          ),
        SizedBox(height: spacing.lg),
        VoterFaces(
          players: widget.players,
          // Whatever the server last said, plus my own vote, which I know.
          voted: ids == null ? null : {...ids, if (hasVoted) me.id},
        ),
        if (allVoted && !widget.isHost) ...[
          SizedBox(height: spacing.lg),
          OnlineWaitingNote(text: l10n.allVotesWaitingHost),
        ],
      ],
    );
  }

  /// The crew at the bottom of the waiting screen, when the screen is roomy.
  Widget? _crew(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    if (size.height < 700 || MediaQuery.textScalerOf(context).scale(1) > 1.3) {
      return null;
    }
    return Padding(
      padding: EdgeInsets.only(bottom: GameTokens.of(context).spacing.sm),
      child: Column(
        children: [
          CrewRow(
            unit: math.min(size.width / 360, 1.2),
            hide: kAlwaysDismissedAnimation,
          ),
          Container(
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.of(context).cardBorder,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }

  Widget? _action(
    BuildContext context, {
    required bool picking,
    required Player? selected,
  }) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final round = widget.round;
    final skip = widget.isHost
        ? TextButton(
            key: const Key('online-host-skip-control'),
            style: quietActionStyle(context),
            onPressed: _skip,
            child: Text(l10n.roundSkipVoting),
          )
        : null;

    if (round.allRequiredVotesSubmitted) {
      if (!widget.isHost) return null;
      return GameButton(
        key: const Key('voting-show-results'),
        label: widget.isFinalizingVoting
            ? l10n.finalizingResults
            : l10n.roundShowResult,
        onPressed: widget.isFinalizingVoting ? null : widget.onShowResults,
      );
    }
    if (!picking) {
      final crew = widget.currentPlayer == null ? null : _crew(context);
      if (crew == null) return skip;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [crew, ?skip],
      );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        VoteConfirmSlot(
          candidateNames: [for (final p in _candidates) p.username],
          buttonKey: const Key('online-confirm-vote'),
          pickedName: selected?.username,
          submitted: round.submittedVoteCount,
          total: round.requiredVoteCount,
          sending: _sending,
          onConfirm: () {
            if (selected != null) _confirm(selected.id);
          },
        ),
        if (skip != null) ...[SizedBox(height: spacing.xs), skip],
      ],
    );
  }
}
