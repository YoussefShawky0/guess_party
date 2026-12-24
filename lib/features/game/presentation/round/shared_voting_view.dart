import 'dart:async';

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import 'round_countdown.dart';
import 'round_rules.dart';
import 'round_stage.dart';
import 'suspect_grid.dart';

class SharedVotingView extends StatefulWidget {
  const SharedVotingView({
    super.key,
    required this.round,
    required this.players,
    required this.onLeave,
    required this.onTimeUp,
    required this.onSecond,
    required this.onVote,
    required this.onSkipVoting,
    required this.onShowResult,
  });

  final RoundInfo round;
  final List<Player> players;
  final VoidCallback onLeave;
  final VoidCallback onTimeUp;
  final ValueChanged<int> onSecond;
  final Future<bool> Function(String voterId, String suspectId) onVote;
  final VoidCallback? onSkipVoting;
  final VoidCallback? onShowResult;

  Player? get _voter =>
      round.allRequiredVotesSubmitted ? null : currentVoter(players, round);

  @override
  State<SharedVotingView> createState() => _SharedVotingViewState();
}

class _SharedVotingViewState extends State<SharedVotingView> {
  String? _selectedId;
  Future<bool>? _pendingVote;
  Timer? _voteSyncTimeout;

  @override
  void didUpdateWidget(SharedVotingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.round.id != widget.round.id ||
        oldWidget._voter?.id != widget._voter?.id) {
      _selectedId = null;
      _pendingVote = null;
      _voteSyncTimeout?.cancel();
    }
  }

  @override
  void dispose() {
    _voteSyncTimeout?.cancel();
    super.dispose();
  }

  Future<void> _confirm(String voterId, String suspectId) async {
    if (_pendingVote != null) return;
    final vote = widget.onVote(voterId, suspectId);
    setState(() {
      _pendingVote = vote;
    });
    final accepted = await vote;
    if (!mounted || _pendingVote != vote) return;
    if (accepted) {
      _voteSyncTimeout = Timer(const Duration(seconds: 10), () {
        setState(() => _pendingVote = null);
      });
    } else {
      setState(() => _pendingVote = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final voter = widget._voter;
    final candidates = widget.players.where((player) => player.id != voter?.id);
    final selected = candidates
        .where((player) => player.id == _selectedId)
        .firstOrNull;
    final locked = _pendingVote != null;

    return RoundLayout(
      stage: RoundStage(
        color: AppColors.stageVote,
        title: l10n.votingPhase,
        onLeave: widget.onLeave,
        trailing: RoundCountdown(
          phaseEndTime: widget.round.phaseEndTime,
          onTimeUp: widget.onTimeUp,
          onSecond: widget.onSecond,
          builder: (context, seconds) =>
              RoundTimerPill(remainingSeconds: seconds),
        ),
        child: voter == null
            ? const _AllVoted()
            : _VotingTurn(
                voter: voter,
                compact: widget.players.length > 5,
                submitted: widget.round.submittedVoteCount,
                total: widget.round.requiredVoteCount,
              ),
      ),
      body: voter == null
          ? _Voters(players: widget.players)
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.roundWhoSuspect,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                SizedBox(height: spacing.md),
                SuspectGrid(
                  candidates: candidates.toList(),
                  selectedId: selected?.id,
                  onSelect: locked
                      ? null
                      : (id) => setState(() => _selectedId = id),
                ),
              ],
            ),
      action: voter == null
          ? GameButton(
              label: l10n.roundShowResult,
              onPressed: widget.round.allRequiredVotesSubmitted
                  ? widget.onShowResult
                  : null,
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GameButton(
                  label: selected == null
                      ? l10n.roundPickSuspect
                      : l10n.roundConfirmVote(selected.username),
                  onPressed: selected == null || locked
                      ? null
                      : () => _confirm(voter.id, selected.id),
                ),
                TextButton(
                  onPressed: widget.onSkipVoting,
                  child: Text(l10n.roundSkipVoting),
                ),
              ],
            ),
    );
  }
}

class _AllVoted extends StatelessWidget {
  const _AllVoted();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: [
        Text(
          l10n.roundAllVoted,
          textAlign: TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(color: Colors.white),
        ),
        SizedBox(height: GameTokens.of(context).spacing.xs),
        Text(l10n.roundAllVotedHelp, textAlign: TextAlign.center),
      ],
    );
  }
}

/// Everyone's face, all alike: nothing here hints at who got votes.
class _Voters extends StatelessWidget {
  const _Voters({required this.players});

  final List<Player> players;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: spacing.lg),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: spacing.lg,
        runSpacing: spacing.lg,
        children: [
          for (final player in players)
            SizedBox(
              width: 88,
              child: Column(
                children: [
                  PlayerAvatar(
                    name: player.username,
                    size: 72,
                    avatarId: AvatarCatalog.resolve(
                      player.avatarId,
                      seed: player.userId,
                    ),
                  ),
                  SizedBox(height: spacing.xs),
                  Text(
                    player.username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _VotingTurn extends StatelessWidget {
  const _VotingTurn({
    required this.voter,
    required this.compact,
    required this.submitted,
    required this.total,
  });

  final Player voter;
  final bool compact;
  final int submitted;
  final int total;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final face = PlayerAvatar(
      name: voter.username,
      size: compact ? 56 : 72,
      avatarId: AvatarCatalog.resolve(voter.avatarId, seed: voter.userId),
    );
    final instructions = Column(
      crossAxisAlignment: compact
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.center,
      children: [
        Text(
          l10n.roundYourTurn(voter.username),
          textAlign: compact ? TextAlign.start : TextAlign.center,
          style: Theme.of(
            context,
          ).textTheme.headlineSmall?.copyWith(color: Colors.white),
        ),
        Text(
          l10n.roundVotePrivate,
          textAlign: compact ? TextAlign.start : TextAlign.center,
        ),
        SizedBox(height: spacing.xs),
        Text(l10n.roundVotedCount(submitted, total)),
      ],
    );
    return compact
        ? Row(
            children: [
              face,
              SizedBox(width: spacing.md),
              Expanded(child: instructions),
            ],
          )
        : Column(
            children: [
              face,
              SizedBox(height: spacing.sm),
              instructions,
            ],
          );
  }
}
