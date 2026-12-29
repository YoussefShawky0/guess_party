import 'package:flutter/material.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/presentation/widgets/talk_word_card.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/round/online_hints_view.dart';
import 'package:guess_party/features/game/presentation/round/online_result_action.dart';
import 'package:guess_party/features/game/presentation/round/online_voting_view.dart';
import 'package:guess_party/features/game/presentation/round/round_result_view.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/chat_widget.dart';

import 'character_card.dart';

/// The online round screen. Picks the view of the current phase and keeps the
/// word card's open/closed state, so it survives new messages and the switch
/// from hints to voting.
class OnlineGameContent extends StatefulWidget {
  final GameLoaded state;
  final Player? currentPlayer;
  final bool isFinalizingVoting;
  final bool nextRoundBlocked;
  final VoidCallback onPhaseTimeUp;
  final VoidCallback onSkipHints;
  final VoidCallback onSkipVoting;
  final VoidCallback onShowResults;
  final VoidCallback onNextRound;
  final VoidCallback onGameEnd;
  final ValueChanged<String> onVote;
  final VoidCallback onLeave;

  /// Set by the game screen when the app lost focus before this widget
  /// existed (for example while the game was loading).
  final bool coverWord;

  /// Called when the player opens the word again.
  final VoidCallback? onWordRevealed;

  const OnlineGameContent({
    super.key,
    required this.state,
    required this.currentPlayer,
    required this.isFinalizingVoting,
    required this.onPhaseTimeUp,
    required this.onSkipHints,
    required this.onSkipVoting,
    required this.onShowResults,
    required this.onNextRound,
    required this.onGameEnd,
    required this.onVote,
    required this.onLeave,
    this.coverWord = false,
    this.nextRoundBlocked = false,
    this.onWordRevealed,
  });

  @override
  State<OnlineGameContent> createState() => _OnlineGameContentState();
}

class _OnlineGameContentState extends State<OnlineGameContent>
    with WidgetsBindingObserver {
  bool _needsRevealAfterBackground = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // A card that first appears while the app is away starts covered.
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _needsRevealAfterBackground =
        lifecycle != null && lifecycle != AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    setState(() => _needsRevealAfterBackground = true);
  }

  /// Below this height (in logical pixels) the hints screen is in its tight
  /// layout. A 640 px phone without the keyboard has about 600.
  static const double _compactBelowHeight = 500;

  /// The round whose card the player closed. A new round id shows it again.
  String? _hiddenRoundId;

  @override
  Widget build(BuildContext context) {
    final gameState = widget.state.gameState;
    final round = gameState.currentRound;
    final players = gameState.players;
    if (players.isEmpty) {
      return RoundStatusLayout(
        title: context.l10n.game,
        onLeave: widget.onLeave,
        child: Center(
          child: Text(
            context.l10n.waitingForPlayers,
            style: softText(
              context,
              size: 14,
              color: AppColors.of(context).textSecondary,
            ),
          ),
        ),
      );
    }

    final currentPlayerId = widget.currentPlayer?.id;
    final identityUnresolved =
        currentPlayerId == null || currentPlayerId.isEmpty;
    final isHost = widget.currentPlayer?.isHost == true;

    switch (round.phase) {
      case GamePhase.hints:
        // The screen's Scaffold takes the keyboard's height away from this
        // box, so a short box means the keyboard is open.
        return LayoutBuilder(
          builder: (context, box) {
            final compact =
                MediaQuery.viewInsetsOf(context).bottom > 0 ||
                box.maxHeight < _compactBelowHeight;
            return ChatWidget(
              roomId: gameState.roomId,
              roundId: round.id,
              currentPlayerId: currentPlayerId ?? gameState.currentPlayerId,
              players: players,
              participantIds: round.playerIds.toSet(),
              hintText: context.l10n.roundWriteHint,
              compact: compact,
              stageBuilder: (playerRow) => OnlineHintsView(
                roundNumber: round.roundNumber,
                totalRounds: gameState.totalRounds,
                phaseEndTime: round.phaseEndTime,
                onTimeUp: widget.onPhaseTimeUp,
                onLeave: widget.onLeave,
                wordCard: _wordCard(
                  context,
                  round,
                  identityUnresolved,
                  talkCompact: compact,
                ),
                playerRow: playerRow,
                onVoteNow: isHost ? widget.onSkipHints : null,
                compact: compact,
              ),
            );
          },
        );
      case GamePhase.voting:
        return OnlineVotingView(
          key: ValueKey('voting-${round.id}'),
          round: round,
          players: players,
          currentPlayer: widget.currentPlayer,
          nonFatalMessageId: widget.state.nonFatalMessageId,
          isHost: isHost,
          isFinalizingVoting: widget.isFinalizingVoting,
          wordCard: _wordCard(context, round, identityUnresolved),
          onVote: widget.onVote,
          onSkipVoting: widget.onSkipVoting,
          onShowResults: widget.onShowResults,
          onTimeUp: widget.onPhaseTimeUp,
          onLeave: widget.onLeave,
        );
      case GamePhase.results:
        return RoundResultView(
          round: round,
          players: players,
          playerScores: gameState.playerScores,
          totalRounds: gameState.totalRounds,
          onLeave: widget.onLeave,
          action: OnlineResultAction(
            isHost: isHost,
            isLastRound: gameState.isLastRound,
            nextRoundBlocked: widget.nextRoundBlocked,
            onNextRound: widget.onNextRound,
            onGameEnd: widget.onGameEnd,
          ),
        );
    }
  }

  Widget _wordCard(
    BuildContext context,
    RoundInfo round,
    bool identityUnresolved, {
    bool? talkCompact,
  }) {
    final isImposter =
        !identityUnresolved && round.isImposter(widget.currentPlayer!.id);
    final character = round.character;
    final covered = widget.coverWord || _needsRevealAfterBackground;
    // Never guess a role: without an identity, or without the word for
    // someone who is not the imposter, keep syncing.
    if (identityUnresolved || (!isImposter && character == null)) {
      return const OnlineRoleSyncCard();
    }
    final word =
        character?.displayName(Localizations.localeOf(context).languageCode) ??
        '';
    final hidden = covered || _hiddenRoundId == round.id;
    void toggle() {
      final lifecycle = WidgetsBinding.instance.lifecycleState;
      if (lifecycle != null && lifecycle != AppLifecycleState.resumed) return;
      setState(() {
        _hiddenRoundId = hidden ? null : round.id;
        _needsRevealAfterBackground = false;
      });
      if (covered) widget.onWordRevealed?.call();
    }

    if (talkCompact != null) {
      final l10n = context.l10n;
      return TalkWordCard(
        caption: hidden
            ? l10n.roundTapToShow
            : isImposter
            ? l10n.talkYourRole
            : l10n.talkYourWord,
        title: hidden
            ? l10n.roundCardHidden
            : isImposter
            ? l10n.youAreImposter
            : word,
        color: hidden
            ? AppColors.stageHidden
            : isImposter
            ? AppColors.imposterCardBg
            : AppColors.stageInnocent,
        captionColor: hidden
            ? AppColors.textSecondary
            : isImposter
            ? AppColors.imposterCardSubtext
            : AppColors.talkWordCaption,
        compact: talkCompact,
        onTap: toggle,
      );
    }
    return CharacterCard(
      isImposter: isImposter,
      word: word,
      hidden: hidden,
      onToggle: toggle,
    );
  }
}

class OnlineRoleSyncCard extends StatelessWidget {
  const OnlineRoleSyncCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.of(context).cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.of(context).cardBorder, width: 1.5),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 3,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              context.l10n.syncingRole,
              style: softText(
                context,
                size: 14,
                color: AppColors.of(context).textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
