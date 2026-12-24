import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart'
    show StoreSource;
import 'package:guess_party/core/services/interstitial_ad_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/challenges/presentation/views/widgets/new_challenges_card.dart';
import 'package:guess_party/features/cups/presentation/cubit/game_over_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/game_over_cup_card.dart';
import 'package:guess_party/features/friends/domain/entities/friend_relation.dart';
import 'package:guess_party/features/friends/presentation/cubit/room_friends_cubit.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/room/presentation/cubit/rematch_invite_cubit.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/new_badges_card.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'widgets/friend_add_control.dart';
import 'widgets/game_over_ranking.dart';
import 'widgets/game_over_remove_ads_line.dart';
import 'widgets/leaderboard_list_widget.dart';
import 'widgets/rematch_invite_card.dart';
import 'widgets/podium_widget.dart';
import 'package:guess_party/l10n/l10n.dart';

class GameOverView extends StatefulWidget {
  final List<Player> players;
  final Map<String, int> playerScores;
  final InterstitialAdService adService;

  /// The finished room. Without it (and [currentUserId] and
  /// [roomRepository]) there is no Play Again and no rematch invite.
  final String? roomId;
  final String gameMode;
  final String? currentUserId;
  final RoomRepository? roomRepository;

  /// Builds the invite cubit for invited (non-host) Online players. The view
  /// starts and closes it.
  final RematchInviteCubit Function()? createRematchInviteCubit;

  /// Builds the stats cubit used to announce new badges (both modes).
  /// The view loads and closes it; failures stay silent.
  final PlayerStatsCubit Function()? createPlayerStatsCubit;

  /// Builds the cubit behind the "add friend" controls. Online Mode only: the
  /// controls never show in Shared-Device Mode, even when this is set. The
  /// view loads and closes it; failures stay silent.
  final RoomFriendsCubit Function()? createRoomFriendsCubit;

  /// Builds the cubit behind the "Challenge complete!" card. Online Mode
  /// only, like the friend controls: never used in Shared-Device Mode, even
  /// when set. The view loads and closes it; failures stay silent.
  final ChallengesCubit Function()? createChallengesCubit;

  /// Builds the cubit behind the cup card and "Play again keeps the cup".
  /// Online Mode only, like the friend controls: never used in Shared-Device
  /// Mode, even when set. The view loads and closes it; failures stay silent.
  final GameOverCupCubit Function()? createGameOverCupCubit;

  /// Without it there is no "Remove ads" line. With it, the line shows only
  /// when an ad had already appeared by the time this screen opened.
  final StoreService? storeService;

  const GameOverView({
    super.key,
    required this.players,
    required this.playerScores,
    this.adService = const DisabledInterstitialAdService(),
    this.roomId,
    this.gameMode = GameConstants.gameModeOnline,
    this.currentUserId,
    this.roomRepository,
    this.createRematchInviteCubit,
    this.createPlayerStatsCubit,
    this.createRoomFriendsCubit,
    this.createChallengesCubit,
    this.createGameOverCupCubit,
    this.storeService,
  });

  @override
  State<GameOverView> createState() => _GameOverViewState();
}

class _GameOverViewState extends State<GameOverView> {
  /// Single-flight guard shared by Back to Home, Play Again and Join.
  bool _leaving = false;
  bool _preparingRematch = false;
  RematchInviteCubit? _inviteCubit;
  PlayerStatsCubit? _statsCubit;
  RoomFriendsCubit? _friendsCubit;
  ChallengesCubit? _challengesCubit;
  GameOverCupCubit? _cupCubit;

  /// Read when the screen opens: the ad this very game ends with is not a
  /// reason to offer "Remove ads".
  late final bool _adWasShown;

  List<Player> get players => widget.players;
  Map<String, int> get playerScores => widget.playerScores;

  @override
  void initState() {
    super.initState();
    _adWasShown = widget.adService.hasShownAd;
    widget.adService.preload();
    if (_canInvite) {
      _inviteCubit = widget.createRematchInviteCubit!()..start();
    }
    // Both modes: Shared-Device games count toward games and rounds played,
    // so they can unlock badges too. Fire and forget: the buttons never wait
    // for the stats.
    _statsCubit = widget.createPlayerStatsCubit?.call()?..load();
    _startFriends();
    _startChallenges();
    _startCup();
  }

  /// The cup is an extra: every failure ends in "no card".
  void _startCup() {
    if (widget.createGameOverCupCubit == null ||
        widget.gameMode != GameConstants.gameModeOnline) {
      return;
    }
    try {
      final cubit = widget.createGameOverCupCubit!();
      _cupCubit = cubit;
      cubit.load().catchError((_) {});
    } catch (_) {
      // Keeps the cubit (if it was built) with no data.
    }
  }

  /// Challenges are an extra: every failure ends in "no card".
  void _startChallenges() {
    if (widget.createChallengesCubit == null ||
        widget.gameMode != GameConstants.gameModeOnline) {
      return;
    }
    try {
      final cubit = widget.createChallengesCubit!();
      _challengesCubit = cubit;
      cubit.load().catchError((_) {});
    } catch (_) {
      // Keeps the cubit (if it was built) with no data.
    }
  }

  /// Friends are an extra: nothing here may break the results, so every
  /// failure ends in "no friend controls".
  void _startFriends() {
    if (widget.createRoomFriendsCubit == null ||
        widget.gameMode != GameConstants.gameModeOnline) {
      return;
    }
    try {
      final cubit = widget.createRoomFriendsCubit!();
      _friendsCubit = cubit;
      cubit.load().catchError((_) {});
    } catch (_) {
      // Keeps the cubit (if it was built) with empty relations.
    }
  }

  @override
  void dispose() {
    _inviteCubit?.close();
    _statsCubit?.close();
    _friendsCubit?.close();
    _challengesCubit?.close();
    _cupCubit?.close();
    super.dispose();
  }

  Player? get _hostPlayer {
    for (final p in players) {
      if (p.isHost) return p;
    }
    return null;
  }

  /// The signed-in user is the host of the finished room.
  bool get _isHost {
    final userId = widget.currentUserId;
    if (userId == null) return false;
    for (final p in players) {
      if (p.userId == userId && p.isHost) return true;
    }
    return false;
  }

  bool get _canPlayAgain =>
      widget.roomId != null && widget.roomRepository != null && _isHost;

  bool get _canInvite =>
      widget.roomId != null &&
      widget.currentUserId != null &&
      widget.createRematchInviteCubit != null &&
      widget.gameMode == GameConstants.gameModeOnline &&
      !_isHost;

  Future<void> _playAgain() async {
    if (_leaving || !_canPlayAgain) return;
    _leaving = true;
    setState(() => _preparingRematch = true);

    final repository = widget.roomRepository!;
    final roomResult = await repository.getRoomDetails(roomId: widget.roomId!);
    if (!mounted) return;

    final room = roomResult.fold((_) => null, (r) => r);
    if (room == null) {
      final code = roomResult.fold((f) => f.code, (_) => AppErrorCode.unknown);
      _leaving = false;
      setState(() => _preparingRematch = false);
      ErrorSnackBar.show(context, localizedErrorMessage(context.l10n, code));
      return;
    }

    var seedPlayers = players;
    if (room.gameMode == GameConstants.gameModeLocal) {
      // Fresh rows carry createdAt, which keeps the host first.
      final playersResult = await repository.getRoomPlayers(
        roomId: widget.roomId!,
      );
      if (!mounted) return;
      seedPlayers = playersResult.getOrElse(() => players);
    }

    // Whatever the cup card knows now; a missing answer just means no cup.
    final seed = RematchSeed.fromFinishedRoom(
      room,
      seedPlayers,
      cupId: _cupCubit?.state.roomCup?.cup?.id,
    );
    await widget.adService.showAfterGameIfReady();
    if (!mounted) return;
    context.go(AppRoutes.createRoom, extra: seed);
  }

  Future<void> _goToRematchRoom(String newRoomId) async {
    if (_leaving) return;
    _leaving = true;
    await widget.adService.showAfterGameIfReady();
    if (!mounted) return;
    context.go(AppRoutes.roomWaiting(newRoomId));
  }

  void _onInviteState(BuildContext context, RematchInviteState state) {
    if (state is RematchJoined) {
      _goToRematchRoom(state.roomId);
    } else if (state is RematchFailed) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.code),
      );
    }
  }

  Widget _buildInviteCard() {
    return BlocBuilder<RematchInviteCubit, RematchInviteState>(
      bloc: _inviteCubit,
      builder: (context, state) {
        if (state is! RematchInvited && state is! RematchJoining) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: RematchInviteCard(
            hostName: _hostPlayer?.username ?? '',
            isJoining: state is RematchJoining,
            onJoin: () => _inviteCubit?.accept(),
            onDecline: () => _inviteCubit?.decline(),
          ),
        );
      },
    );
  }

  /// The control for [player], or null when friends are off. Relations are
  /// keyed by the players row id, not the account id. Nothing is shown for
  /// me: my own id is never in the map.
  Widget Function(Player)? get _friendControlBuilder {
    final cubit = _friendsCubit;
    if (cubit == null) return null;
    return (player) => BlocBuilder<RoomFriendsCubit, RoomFriendsState>(
      bloc: cubit,
      buildWhen: (a, b) =>
          a.relations[player.id] != b.relations[player.id] ||
          a.busyPlayerIds.contains(player.id) !=
              b.busyPlayerIds.contains(player.id),
      builder: (context, state) => FriendAddControl(
        name: player.username,
        relation: state.relations[player.id],
        busy: state.busyPlayerIds.contains(player.id),
        onPressed: () => _addFriend(cubit, player),
      ),
    );
  }

  Future<void> _addFriend(RoomFriendsCubit cubit, Player player) async {
    final result = await cubit.add(player.id);
    if (!mounted) return;
    final l10n = context.l10n;
    result.fold(
      (failure) => ErrorSnackBar.show(
        context,
        localizedErrorMessage(l10n, failure.code),
      ),
      (outcome) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              outcome == FriendRequestOutcome.accepted
                  ? l10n.friendRequestAcceptedNotice
                  : l10n.friendRequestSentNotice,
            ),
          ),
        ),
    );
  }

  Widget _buildNewBadgesCard() {
    return BlocBuilder<PlayerStatsCubit, PlayerStatsState>(
      bloc: _statsCubit,
      builder: (context, state) {
        if (state is! StatsLoaded || state.newBadges.isEmpty) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: NewBadgesCard(badges: state.newBadges),
        );
      },
    );
  }

  Widget _buildNewChallengesCard() {
    return BlocBuilder<ChallengesCubit, ChallengesState>(
      bloc: _challengesCubit,
      builder: (context, state) {
        final data = state.data;
        final announced = state.announcement?.keys ?? const [];
        final earned = <WeeklyChallenge>[
          for (final key in announced)
            if (data?.challenge(key) case final WeeklyChallenge challenge)
              challenge,
        ];
        if (earned.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsetsDirectional.only(bottom: 16),
          child: NewChallengesCard(challenges: earned),
        );
      },
    );
  }

  void _openStore() {
    // Not while leaving or joining a rematch: those flows own the screen.
    if (_leaving || _inviteCubit?.state is RematchJoining) return;
    context.push<void>(AppRoutes.store, extra: StoreSource.gameOver);
  }

  /// The game is over, so the ad can't interrupt play in either mode.
  Future<void> _goHome() async {
    if (_leaving) return;
    _leaving = true;
    await widget.adService.showAfterGameIfReady();
    if (!mounted) return;
    context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) {
    final standings = rankGameOverPlayers(players, playerScores);
    // Nobody scored: no podium, just the players.
    final hasWinner = standings.isNotEmpty && standings.first.score > 0;
    final top3 = hasWinner ? standings.take(3).toList() : <RankedPlayer>[];
    final rest = standings.skip(top3.length).toList();
    final online = widget.gameMode == GameConstants.gameModeOnline;
    final currentUserId = online ? widget.currentUserId : null;
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final headline = switch (standings) {
      _ when !hasWinner => l10n.gameOverNoWinner,
      [_, final second, ...] when second.place == 1 => l10n.gameOverTie,
      [final first, ...] => l10n.gameOverWinner(isolate(first.player.username)),
      [] => l10n.gameOverNoWinner,
    };

    final content = PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) => _goHome(),
      child: Scaffold(
        backgroundColor: colors.background,
        // The game is over, so the background is allowed here (never during
        // rounds).
        body: AnimatedGameBackground(
          child: SafeArea(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      24,
                      24,
                      24,
                      8,
                    ),
                    child: Column(
                      children: [
                        Text(
                          l10n.gameOver,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.textMuted),
                        ),
                        const SizedBox(height: 4),
                        Semantics(
                          header: true,
                          child: Text(
                            headline,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(color: colors.textPrimary),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (top3.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        12,
                        16,
                        0,
                      ),
                      child: PodiumWidget(
                        standings: top3,
                        currentUserId: currentUserId,
                        reserveFriendControl: online,
                        friendControlBuilder: _friendControlBuilder,
                      ),
                    ),
                  ),
                if (rest.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        16,
                        12,
                        16,
                        0,
                      ),
                      child: LeaderboardListWidget(
                        standings: rest,
                        showPlaces: hasWinner,
                        currentUserId: currentUserId,
                        reserveFriendControl: online,
                        friendControlBuilder: _friendControlBuilder,
                      ),
                    ),
                  ),

                // ─── Back to Home button ──────────────────────────────────
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_statsCubit != null) _buildNewBadgesCard(),
                          if (_challengesCubit != null)
                            _buildNewChallengesCard(),
                          if (_cupCubit != null)
                            GameOverCupCard(
                              cubit: _cupCubit!,
                              onOpen: (cupId) =>
                                  context.push(AppRoutes.cup(cupId)),
                            ),
                          if (_inviteCubit != null) _buildInviteCard(),
                          if (_canPlayAgain) ...[
                            GameButton(
                              key: const Key('game-over-play-again'),
                              label: context.l10n.playAgain,
                              // The spinner replaces the icon (not the
                              // label), as before the redesign.
                              icon: _preparingRematch
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Icon(Icons.replay_rounded),
                              onPressed: _leaving ? null : _playAgain,
                            ),
                            const SizedBox(height: 12),
                          ],
                          // One primary per screen: Home is secondary when the
                          // host has Play Again.
                          GameButton(
                            key: const Key('game-over-home'),
                            label: context.l10n.backToHome,
                            icon: const Icon(Icons.home_rounded),
                            variant: _canPlayAgain
                                ? GameButtonVariant.secondary
                                : GameButtonVariant.primary,
                            onPressed: _goHome,
                          ),
                          if (widget.storeService != null && _adWasShown)
                            GameOverRemoveAdsLine(
                              store: widget.storeService!,
                              onOpen: _openStore,
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final cubit = _inviteCubit;
    if (cubit == null) return content;
    return BlocListener<RematchInviteCubit, RematchInviteState>(
      bloc: cubit,
      listener: _onInviteState,
      child: content,
    );
  }
}
