import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/game/presentation/round/round_result_view.dart';
import 'package:guess_party/features/game/presentation/round/round_rules.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/features/game/presentation/round/shared_hints_view.dart';
import 'package:guess_party/features/game/presentation/round/shared_voting_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_loading_indicator.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_snackbars.dart';
import 'package:guess_party/features/game/presentation/views/widgets/leave_game_dialog.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

class LocalModeGameScreen extends StatefulWidget {
  final String roomId;
  final AuthSessionService session;

  const LocalModeGameScreen({
    super.key,
    required this.roomId,
    required this.session,
  });

  @override
  State<LocalModeGameScreen> createState() => _LocalModeGameScreenState();
}

class _LocalModeGameScreenState extends State<LocalModeGameScreen> {
  final _progressingHints = <String>{};
  String? _isFinalizingVotingRoundId;
  bool _isStartingNextRound = false;
  bool _isEndingGame = false;
  int? _lastWarningId;

  GameLoaded? _currentPhase(String roundId, GamePhase phase) {
    final state = context.read<GameCubit>().state;
    if (state is! GameLoaded) return null;
    final round = state.gameState.currentRound;
    return round.id == roundId && round.phase == phase ? state : null;
  }

  void _handlePhaseTimeUp(RoundInfo round) {
    if (round.phase == GamePhase.hints) {
      unawaited(_finishTalking(round.id));
    } else {
      unawaited(_finalizeVoting(round.id, reason: 'timer'));
    }
  }

  Future<void> _finishTalking(String roundId) async {
    if (_progressingHints.contains(roundId) ||
        _currentPhase(roundId, GamePhase.hints) == null) {
      return;
    }
    final cubit = context.read<GameCubit>();
    setState(() => _progressingHints.add(roundId));
    try {
      await cubit.progressPhase(roundId);
    } finally {
      if (mounted) setState(() => _progressingHints.remove(roundId));
    }
  }

  Future<void> _finalizeVoting(String roundId, {required String reason}) async {
    if (_isFinalizingVotingRoundId == roundId) return;
    final state = _currentPhase(roundId, GamePhase.voting);
    if (state == null ||
        (reason == 'all_votes' &&
            !state.gameState.currentRound.allRequiredVotesSubmitted)) {
      return;
    }
    final cubit = context.read<GameCubit>();
    setState(() => _isFinalizingVotingRoundId = roundId);
    try {
      await cubit.finalizeVoting(roundId, reason);
    } finally {
      if (mounted && _isFinalizingVotingRoundId == roundId) {
        setState(() => _isFinalizingVotingRoundId = null);
      }
    }
  }

  Future<bool> _sendVote(
    String roundId,
    String voterId,
    String suspectId,
  ) async {
    final game = _currentPhase(roundId, GamePhase.voting)?.gameState;
    if (game == null ||
        _isFinalizingVotingRoundId == roundId ||
        game.currentRound.allRequiredVotesSubmitted ||
        currentVoter(game.players, game.currentRound)?.id != voterId ||
        voterId == suspectId ||
        !game.players.any((player) => player.id == suspectId)) {
      return false;
    }
    return context.read<GameCubit>().sendVote(
      roundId: roundId,
      voterId: voterId,
      votedPlayerId: suspectId,
    );
  }

  Future<void> _confirmSkipVoting(String roundId) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => GameDialog(
        title: l10n.skipVoting,
        message: l10n.skipPhaseConfirmation(l10n.resultsPhase),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.of(dialogContext).textMuted,
            ),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
            child: Text(l10n.skip),
          ),
        ],
      ),
    );
    if (mounted && confirmed == true) {
      await _finalizeVoting(roundId, reason: 'host_skip');
    }
  }

  Future<void> _startNextRound(GameLoaded state) async {
    final round = state.gameState.currentRound;
    final nextRoundNumber = round.roundNumber + 1;
    final router = GoRouter.of(context);
    final gameCubit = context.read<GameCubit>();

    final created = await gameCubit.createNewRound(
      roomId: widget.roomId,
      roundNumber: nextRoundNumber,
    );
    if (!mounted || !created) return;
    router.go(AppRoutes.roomRoleReveal(widget.roomId));
  }

  Future<void> _confirmLeave() async {
    final router = GoRouter.of(context);
    final gameCubit = context.read<GameCubit>();
    final choice = await showLocalLeaveGameDialog(
      context,
      canEndGame: gameCubit.state is GameLoaded,
      endingGame: _isEndingGame,
    );
    if (!mounted) return;
    switch (choice) {
      case LocalLeaveChoice.stay:
        return;
      case LocalLeaveChoice.leave:
        gameCubit.trackLeftEarly();
        router.go(AppRoutes.home);
      case LocalLeaveChoice.endGame:
        await _endGame(gameCubit);
    }
  }

  /// Ends the game for everyone at this device. Success lands on Game Over
  /// through the GameEnded listener; a refusal keeps the game open and the
  /// cubit shows the usual message.
  Future<void> _endGame(GameCubit gameCubit) async {
    if (_isEndingGame) return;
    setState(() => _isEndingGame = true);
    final ended = await gameCubit.finishGame(widget.roomId);
    if (mounted && !ended) setState(() => _isEndingGame = false);
  }

  @override
  Widget build(BuildContext context) {
    return GameFeedbackListener(
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await _confirmLeave();
        },
        child: Scaffold(
          backgroundColor: AppColors.of(context).background,
          body: BlocConsumer<GameCubit, GameState>(
            listenWhen: (previous, current) =>
                current is GameError ||
                current is GameEnded ||
                (current is GameLoaded && current.nonFatalError != null),
            listener: (context, state) {
              if (state is GameLoaded &&
                  state.nonFatalError != null &&
                  state.nonFatalMessageId != _lastWarningId) {
                _lastWarningId = state.nonFatalMessageId;
                showGameWarningSnackBar(context, state.nonFatalError!);
              }
              if (state is GameError) {
                if (!context.mounted) return;
                showGameErrorSnackBar(context, state.code);
              }
              if (state is GameEnded) {
                if (!context.mounted) return;
                context.go(
                  AppRoutes.roomGameOver(widget.roomId),
                  extra: {
                    'players': sharedDeviceSeats(
                      state.players,
                      widget.session.currentUserId,
                    ),
                    'playerScores': state.playerScores,
                    'gameMode': GameConstants.gameModeLocal,
                  },
                );
              }
            },
            builder: (context, state) {
              if (state is GameLoading) {
                return _buildStatus(const GameLoadingIndicator());
              }

              if (state is GameError) {
                return _buildStatus(
                  ErrorScreen(
                    message: localizedErrorMessage(context.l10n, state.code),
                    onRetry: () {
                      context.read<GameCubit>().loadGameState(
                        roomId: widget.roomId,
                        currentPlayerId: widget.session.currentUserId ?? '',
                      );
                    },
                    onGoBack: () => context.go(AppRoutes.home),
                  ),
                );
              }

              if (state is GameLoaded) {
                return _buildGameContent(state);
              }

              return _buildStatus(Center(child: Text(context.l10n.preparing)));
            },
          ),
        ),
      ),
    );
  }

  Widget _buildStatus(Widget child) => RoundStatusLayout(
    title: context.l10n.sharedDeviceGame,
    onLeave: _confirmLeave,
    child: child,
  );

  Widget _resultAction(GameLoaded state) {
    const key = Key('shared-device-results-action');
    if (state.gameState.isLastRound) {
      return GameButton(
        key: key,
        label: context.l10n.viewFinalLeaderboard,
        variant: GameButtonVariant.reward,
        onPressed: _isEndingGame
            ? null
            : () => _endGame(context.read<GameCubit>()),
      );
    }
    return GameButton(
      key: key,
      label: _isStartingNextRound
          ? context.l10n.creatingRound
          : context.l10n.roundNext,
      onPressed: _isStartingNextRound
          ? null
          : () async {
              setState(() => _isStartingNextRound = true);
              await _startNextRound(state);
              if (mounted) setState(() => _isStartingNextRound = false);
            },
    );
  }

  Widget _buildGameContent(GameLoaded state) {
    final gameState = state.gameState;
    final round = gameState.currentRound;
    final players = sharedDeviceSeats(
      gameState.players,
      widget.session.currentUserId,
    );

    if (players.isEmpty) {
      return _buildStatus(
        Center(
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

    void onSecond(int seconds) => playTickIfDue(context, seconds);
    final finalizing = _isFinalizingVotingRoundId == round.id;
    return switch (round.phase) {
      GamePhase.hints => SharedHintsView(
        key: ValueKey(round.id),
        round: round,
        players: players,
        totalRounds: gameState.totalRounds,
        onLeave: _confirmLeave,
        onFinishTalking: _progressingHints.contains(round.id)
            ? null
            : () => _finishTalking(round.id),
        onTimeUp: () => _handlePhaseTimeUp(round),
        onSecond: onSecond,
      ),
      GamePhase.voting => SharedVotingView(
        key: ValueKey(round.id),
        round: round,
        players: players,
        onLeave: _confirmLeave,
        onTimeUp: () => _handlePhaseTimeUp(round),
        onSecond: onSecond,
        onVote: (voterId, suspectId) => _sendVote(round.id, voterId, suspectId),
        onSkipVoting: finalizing ? null : () => _confirmSkipVoting(round.id),
        onShowResult: finalizing
            ? null
            : () => _finalizeVoting(round.id, reason: 'all_votes'),
      ),
      GamePhase.results => RoundResultView(
        round: round,
        players: players,
        playerScores: gameState.playerScores,
        totalRounds: gameState.totalRounds,
        onLeave: _confirmLeave,
        action: _resultAction(state),
      ),
    };
  }
}
