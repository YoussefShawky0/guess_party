import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/cubit/round_progress.dart';
import 'package:guess_party/features/game/presentation/feedback/game_feedback_listener.dart';
import 'package:guess_party/features/game/presentation/reconnect_notice_gate.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'widgets/online_game_content.dart';
import 'widgets/game_lifecycle_manager.dart';
import 'widgets/game_end_navigation_listener.dart';
import 'widgets/game_connection_feedback.dart';
import 'widgets/game_view_rules.dart';
import 'widgets/game_loading_indicator.dart';
import 'widgets/game_snackbars.dart';
import 'widgets/leave_game_dialog.dart';
import 'package:guess_party/features/game/presentation/round/round_stage.dart';
import 'package:guess_party/l10n/l10n.dart';

class GameView extends StatelessWidget {
  final String roomId;
  final Map<String, int>? preservedScores;
  final AuthSessionService session;
  final RoomRepository roomRepository;
  final GameCubit Function() createGameCubit;

  const GameView({
    super.key,
    required this.roomId,
    required this.session,
    required this.roomRepository,
    required this.createGameCubit,
    this.preservedScores,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<String?>(
      stream: session.userIdChanges,
      initialData: session.currentUserId,
      builder: (context, snapshot) {
        final currentUserId = snapshot.data;
        if (currentUserId == null) {
          return Scaffold(
            backgroundColor: AppColors.of(context).background,
            body: const Center(child: CircularProgressIndicator()),
          );
        }

        return BlocProvider(
          create: (context) => createGameCubit()
            ..loadGameState(
              roomId: roomId,
              currentPlayerId: currentUserId,
              preservedScores: preservedScores,
            ),
          child: GameLifecycleManager(
            roomId: roomId,
            session: session,
            roomRepository: roomRepository,
            child: GameViewContent(
              roomId: roomId,
              roomRepository: roomRepository,
            ),
          ),
        );
      },
    );
  }
}

class GameViewContent extends StatefulWidget {
  final String roomId;
  final RoomRepository roomRepository;

  const GameViewContent({
    super.key,
    required this.roomId,
    required this.roomRepository,
  });

  @override
  State<GameViewContent> createState() => _GameViewContentState();
}

class _GameViewContentState extends State<GameViewContent>
    with WidgetsBindingObserver {
  final ReconnectNoticeGate _reconnectNoticeGate = ReconnectNoticeGate();

  /// The app lost focus since the word was last opened. Kept here because
  /// this screen also exists while the game loads, before the word card.
  bool _coverWord = false;
  late GameState _previousState;
  (String, GamePhase, DateTime)? _handledTimeout;
  Timer? _timeoutRetry;
  int _timeoutGeneration = 0;
  bool _waitingForPlayers = false;
  bool _endingGame = false;
  bool _timeoutRunning = false;
  AppErrorCode? _timeoutError;
  String? _blockedNextRound;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    _previousState = context.read<GameCubit>().state;
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _coverWord = lifecycle != null && lifecycle != AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timeoutRetry?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed || _coverWord || !mounted) return;
    setState(() => _coverWord = true);
  }

  String?
  _isAdvancingHintsRoundId; // Step 8: guard hints→voting duplicate transitions
  String?
  _isFinalizingVotingRoundId; // Track which round is currently finalizing

  bool _isCurrentRoomHost(GameStateEntity gameState) =>
      resolveCurrentRoomPlayer(gameState)?.isHost ?? false;

  bool _shouldAutoFinalizeVoting(GameLoaded previous, GameLoaded current) =>
      shouldAutoFinalizeVoting(
        previous: previous,
        current: current,
        finalizingRoundId: _isFinalizingVotingRoundId,
      );

  Future<bool> _finalizeVotingAndProgress(
    GameCubit cubit,
    String roundId, {
    String reason = 'all_votes',
  }) async {
    if (_isFinalizingVotingRoundId == roundId) return false;
    _isFinalizingVotingRoundId = roundId;
    try {
      return await cubit.finalizeVoting(roundId, reason);
    } catch (_) {
      return false;
    } finally {
      if (_isFinalizingVotingRoundId == roundId) {
        _isFinalizingVotingRoundId = null;
      }
    }
  }

  Future<void> _handleLeaveGame(BuildContext context) async {
    if (_leaving) return;
    final gameCubit = context.read<GameCubit>();
    final before = gameCubit.state;
    final isActivePhase =
        before is GameLoaded &&
        (before.gameState.currentRound.phase == GamePhase.hints ||
            before.gameState.currentRound.phase == GamePhase.voting);

    if (isActivePhase) {
      final shouldLeave = await showLeaveGameDialog(
        context,
        leaveForeground: AppColors.of(context).textPrimary,
      );
      if (!shouldLeave || !context.mounted || _leaving) return;
      gameCubit.trackLeftEarly();
    }

    final current = gameCubit.state;
    final player = switch (current) {
      GameLoaded(:final gameState) => resolveCurrentRoomPlayer(gameState),
      GameWaitingForRound(:final players) =>
        players
            .where(
              (p) =>
                  p.userId == gameCubit.currentPlayerId ||
                  p.id == gameCubit.currentPlayerId,
            )
            .firstOrNull,
      _ => null,
    };
    if (current is GameLoaded && player == null) {
      ErrorSnackBar.show(context, context.l10n.syncingPlayer);
      return;
    }

    _leaving = true;
    _timeoutRetry?.cancel();
    if (player != null) {
      final repository = widget.roomRepository;
      final roomId = widget.roomId;
      try {
        await GameLifecycleManager.leaveAfterHeartbeat(context, () async {
          await repository.leaveRoom(
            playerId: player.id,
            roomId: roomId,
            isHost: player.isHost,
          );
        });
      } catch (_) {
        // Presence expires if the leave request fails.
      }
    }

    if (context.mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    return GameFeedbackListener(
      child: GameEndNavigationListener(
        roomId: widget.roomId,
        states: context.read<GameCubit>().stream,
        child: PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop) return;
            await _handleLeaveGame(context);
          },
          child: Scaffold(
            backgroundColor: AppColors.of(context).background,
            body: BlocConsumer<GameCubit, GameState>(
              listener: _onStateChanged,
              builder: _buildForState,
            ),
          ),
        ),
      ),
    );
  }

  bool _shouldShowFeedback(GameState previous, GameState current) {
    if (previous is GameLoaded && current is GameLoaded) {
      final hasNewInlineMessage =
          current.nonFatalError != null &&
          current.nonFatalMessageId != previous.nonFatalMessageId;
      if (hasNewInlineMessage) return true;

      final reconnectStarted =
          !previous.isReconnecting && current.isReconnecting;
      if (reconnectStarted) {
        _reconnectNoticeGate.startCycle(DateTime.now());
        return false;
      }

      return previous.isReconnecting && !current.isReconnecting;
    }
    return current is GameError ||
        (current is GameLoaded && current.nonFatalError != null);
  }

  void _onStateChanged(BuildContext context, GameState state) {
    final previous = _previousState;
    _previousState = state;
    final timeout = _handledTimeout;
    if (timeout != null && !_matchesTimeout(state, timeout)) {
      _timeoutGeneration++;
      _handledTimeout = null;
      _waitingForPlayers = false;
      _timeoutRetry?.cancel();
    } else if (timeout != null &&
        _waitingForPlayers &&
        _enoughConnected(state)) {
      _waitingForPlayers = false;
      unawaited(
        _runTimeout(
          context.read<GameCubit>(),
          timeout,
          _timeoutGeneration,
          0,
          'timer',
        ),
      );
    }
    if (state is GameLoaded &&
        state.gameState.currentRound.phase == GamePhase.results &&
        state.nonFatalError == AppErrorCode.notEnoughPlayers) {
      _blockedNextRound = state.gameState.currentRound.id;
    }
    if (previous is GameLoaded && state is GameLoaded) {
      final round = state.gameState.currentRound;
      final inheritedTimeout =
          hasBecomeOnlineHost(previous, state) &&
          // Not sure of the time: the countdown asks the server, then reports.
          context.read<GameCubit>().isClockSettled &&
          !round.phaseEndTime.isAfter(context.read<GameCubit>().serverNow);
      final autoFinalize = _shouldAutoFinalizeVoting(previous, state);
      if (inheritedTimeout) {
        _handlePhaseTimeUp(
          context,
          state,
          reason: autoFinalize ? 'all_votes' : 'timer',
        );
      } else if (autoFinalize && !_leaving) {
        unawaited(
          _finalizeVotingAndProgress(context.read<GameCubit>(), round.id),
        );
      }
    }

    // One deadline tells the player about the same failure only once.
    if (_timeoutRunning && state is GameLoaded && state.nonFatalError != null) {
      if (state.nonFatalError == _timeoutError) return;
      _timeoutError = state.nonFatalError;
    }
    if (!_shouldShowFeedback(previous, state)) return;
    if (state is GameError) {
      if (!context.mounted) return;
      showGameErrorSnackBar(context, state.code);
    } else if (state is GameLoaded && state.nonFatalError != null) {
      if (!context.mounted) return;
      if (state.nonFatalError != AppErrorCode.notEnoughPlayers ||
          state.gameState.currentRound.id != _blockedNextRound) {
        showGameWarningSnackBar(context, state.nonFatalError!);
      }
    } else if (state is GameLoaded && !state.isReconnecting) {
      if (!context.mounted) return;
      if (!_reconnectNoticeGate.shouldShowBackOnline(DateTime.now())) {
        return;
      }
      showBackOnlineSnackBar(context);
    }
  }

  Widget _buildForState(BuildContext context, GameState state) {
    if (state is GameLoading) {
      return _buildStatus(context, const GameLoadingIndicator());
    }

    if (state is GameError) {
      return _buildStatus(
        context,
        ErrorScreen(
          message: localizedErrorMessage(context.l10n, state.code),
          onRetry: () {
            context.read<GameCubit>().loadGameState(
              roomId: widget.roomId,
              currentPlayerId: context.read<GameCubit>().currentPlayerId,
            );
          },
          onGoBack: () => context.go(AppRoutes.home),
        ),
      );
    }

    if (state is GameLoaded) {
      return GameConnectionFeedback(
        isReconnecting: state.isReconnecting,
        child: _buildGameContent(context, state),
      );
    }

    if (state is GameWaitingForRound) {
      return GameConnectionFeedback(
        isReconnecting: state.isReconnecting,
        child: _buildStatus(
          context,
          Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    context.l10n.roundWaitingToJoin,
                    textAlign: TextAlign.center,
                  ),
                  // Only the host can move the room on from here.
                  if (_isWaitingHost(context.read<GameCubit>(), state)) ...[
                    const SizedBox(height: 16),
                    GameButton(
                      key: const Key('waiting-end-game'),
                      label: context.l10n.roundEndGame,
                      variant: GameButtonVariant.reward,
                      isLoading: _endingGame,
                      onPressed: () => _endGame(context.read<GameCubit>()),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      );
    }

    return _buildStatus(context, Center(child: Text(context.l10n.preparing)));
  }

  bool _isWaitingHost(GameCubit cubit, GameWaitingForRound state) =>
      state.players.any(
        (p) =>
            p.isHost &&
            (p.userId == cubit.currentPlayerId ||
                p.id == cubit.currentPlayerId),
      );

  Future<void> _endGame(GameCubit cubit) async {
    if (_endingGame) return;
    setState(() => _endingGame = true);
    try {
      await cubit.finishGame(widget.roomId);
    } finally {
      if (mounted) setState(() => _endingGame = false);
    }
  }

  Widget _buildStatus(BuildContext context, Widget child) => RoundStatusLayout(
    title: context.l10n.game,
    onLeave: () => _handleLeaveGame(context),
    child: child,
  );

  Widget _buildGameContent(BuildContext context, GameLoaded state) {
    final currentPlayer = resolveCurrentRoomPlayer(state.gameState);
    final round = state.gameState.currentRound;

    final cubit = context.read<GameCubit>();
    return OnlineGameContent(
      state: state,
      nextRoundBlocked:
          _blockedNextRound == round.id ||
          state.nonFatalError == AppErrorCode.notEnoughPlayers,
      currentPlayer: currentPlayer,
      isFinalizingVoting: _isFinalizingVotingRoundId == round.id,
      coverWord: _coverWord,
      onWordRevealed: () {
        if (mounted && _coverWord) setState(() => _coverWord = false);
      },
      onPhaseTimeUp: () => _handlePhaseTimeUp(context, state),
      onSkipHints: () => _advanceToVoting(cubit, round.id),
      onSkipVoting: () =>
          _finalizeVotingAndProgress(cubit, round.id, reason: 'host_skip'),
      onShowResults: () => _finalizeVotingAndProgress(cubit, round.id),
      onNextRound: () => _startNextRound(context, state),
      onGameEnd: () => context.read<GameCubit>().finishGame(widget.roomId),
      onVote: (votedPlayerId) {
        if (currentPlayer == null) return;
        context.read<GameCubit>().sendVote(
          roundId: round.id,
          voterId: currentPlayer.id,
          votedPlayerId: votedPlayerId,
        );
      },
      onLeave: () => _handleLeaveGame(context),
    );
  }

  void _startNextRound(BuildContext context, GameLoaded state) {
    final round = state.gameState.currentRound;
    final nextRoundNumber = round.roundNumber + 1;

    context.read<GameCubit>().createNewRound(
      roomId: widget.roomId,
      roundNumber: nextRoundNumber,
    );
  }

  /// Hints -> voting, for the host's button and the timer alike. One call per
  /// round at a time, and only while the game is still in hints: the cubit
  /// finalizes voting when it is asked to advance from voting, so a late tap
  /// or timer must never reach it.
  Future<bool> _advanceToVoting(GameCubit cubit, String roundId) async {
    if (_isAdvancingHintsRoundId == roundId) return false;
    final current = cubit.state;
    if (current is! GameLoaded) return false;
    final round = current.gameState.currentRound;
    if (round.id != roundId || round.phase != GamePhase.hints) return false;

    _isAdvancingHintsRoundId = roundId;
    try {
      return await cubit.progressPhase(roundId);
    } catch (_) {
      return false;
    } finally {
      if (_isAdvancingHintsRoundId == roundId) {
        _isAdvancingHintsRoundId = null;
      }
    }
  }

  bool _matchesTimeout(GameState state, (String, GamePhase, DateTime) timeout) {
    if (state is! GameLoaded || !_isCurrentRoomHost(state.gameState)) {
      return false;
    }
    final round = state.gameState.currentRound;
    return timeout == (round.id, round.phase, round.phaseEndTime);
  }

  void _handlePhaseTimeUp(
    BuildContext context,
    GameLoaded state, {
    String reason = 'timer',
  }) {
    final cubit = context.read<GameCubit>();
    final round = state.gameState.currentRound;
    final timeout = (round.id, round.phase, round.phaseEndTime);
    if (_leaving ||
        round.phase == GamePhase.results ||
        !_isCurrentRoomHost(state.gameState) ||
        !_matchesTimeout(cubit.state, timeout) ||
        _handledTimeout == timeout) {
      return;
    }

    _timeoutRetry?.cancel();
    _waitingForPlayers = false;
    _timeoutError = null;
    _handledTimeout = timeout;
    final generation = ++_timeoutGeneration;
    unawaited(_runTimeout(cubit, timeout, generation, 0, reason));
  }

  Future<void> _runTimeout(
    GameCubit cubit,
    (String, GamePhase, DateTime) timeout,
    int generation,
    int attempt,
    String reason,
  ) async {
    bool isCurrent() =>
        mounted &&
        !_leaving &&
        generation == _timeoutGeneration &&
        _matchesTimeout(cubit.state, timeout);
    if (!isCurrent()) return;
    _timeoutRunning = true;
    final accepted = timeout.$2 == GamePhase.hints
        ? await _advanceToVoting(cubit, timeout.$1)
        : await _finalizeVotingAndProgress(cubit, timeout.$1, reason: reason);
    _timeoutRunning = false;
    if (accepted || !isCurrent()) return;

    // Too few connected players is not a glitch to retry: the warning was
    // shown once, and the next player to connect wakes this up again.
    if (timeout.$2 == GamePhase.hints && !_enoughConnected(cubit.state)) {
      _waitingForPlayers = true;
      return;
    }
    _timeoutRetry = Timer(Duration(seconds: 1 << attempt.clamp(0, 4)), () {
      unawaited(_runTimeout(cubit, timeout, generation, attempt + 1, 'timer'));
    });
  }

  bool _enoughConnected(GameState state) =>
      state is! GameLoaded ||
      connectedPlayersForRound(
            game: state.gameState,
            roundId: state.gameState.currentRound.id,
          ) >=
          minConnectedPlayersToAdvance;
}
