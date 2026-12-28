import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/waiting_room_cup_section.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/invite_friends_sheet.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/report/presentation/player_reporting.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'widgets/room_lifecycle_manager.dart';
import 'widgets/waiting_room_cup_binding.dart';
import 'widgets/waiting_room_app_bar.dart';
import 'widgets/waiting_room_body.dart';

class WaitingRoomView extends StatefulWidget {
  final String roomId;
  final String? Function() currentUserIdResolver;
  final Widget Function(String roomId)? playersListBuilder;

  final InviteFriendsCubit Function()? createInviteFriendsCubit;
  final RoomCupCubit Function()? createRoomCupCubit;
  final String? initialCupId;

  /// Without it there is no ⋮ on the seats. Used only for Online rooms.
  final PlayerReporting? reporting;

  const WaitingRoomView({
    super.key,
    required this.roomId,
    required this.currentUserIdResolver,
    this.playersListBuilder,
    this.createInviteFriendsCubit,
    this.createRoomCupCubit,
    this.initialCupId,
    this.reporting,
  });

  @override
  State<WaitingRoomView> createState() => _WaitingRoomViewState();
}

class _WaitingRoomViewState extends State<WaitingRoomView> {
  String? _currentPlayerId;
  bool _isHost = false;
  bool _isOnlineMode = false;
  bool _isLeaving = false;
  bool _hasNavigatedToCountdown = false;
  bool _hasHandledFinishedRoom = false;
  InviteFriendsCubit? _inviteFriendsCubit;
  final _cup = WaitingRoomCupBinding();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = context.read<RoomCubit>().state;
      _syncIdentity(state);
      _syncCup(state);
    });
  }

  @override
  void dispose() {
    _inviteFriendsCubit?.close();
    _cup.cubit?.close();
    super.dispose();
  }

  void _syncCup(RoomState state) {
    if (state is! RoomDetailsLoaded ||
        state.room.gameMode != GameConstants.gameModeOnline ||
        state.room.status != 'waiting') {
      return;
    }
    final players = state.players ?? const <Player>[];
    final me = _playerOf(players);
    if (me == null) return;
    final created = _cup.sync(
      factory: widget.createRoomCupCubit,
      seed: widget.initialCupId,
      isHost: me.isHost,
      playerIds: {for (final player in players) player.id},
    );
    if (created) setState(() {});
  }

  Player? _playerOf(List<Player> players) {
    final userId = widget.currentUserIdResolver();
    if (userId == null) return null;
    for (final p in players) {
      if (p.userId == userId) return p;
    }
    return null;
  }

  Future<void> _openInviteFriends() async {
    final roomCubit = context.read<RoomCubit>();
    final InviteFriendsCubit cubit;
    try {
      cubit = _inviteFriendsCubit ??= widget.createInviteFriendsCubit!();
    } catch (_) {
      return; // Friends are an extra: the room keeps working without them.
    }
    await showInviteFriendsSheet(
      context: context,
      inviteCubit: cubit,
      roomCubit: roomCubit,
    );
  }

  /// The roster holds online players only, so the player can be missing for a
  /// moment: the id (and host flag) then stay as last known.
  void _syncIdentity(RoomState state) {
    if (state is! RoomDetailsLoaded) return;
    final me = _playerOf(state.players ?? const <Player>[]);
    final online = state.room.gameMode == GameConstants.gameModeOnline;
    final changed =
        online != _isOnlineMode ||
        (me != null && (me.id != _currentPlayerId || me.isHost != _isHost));
    if (!changed) return;
    setState(() {
      _isOnlineMode = online;
      if (me != null) {
        _currentPlayerId = me.id;
        _isHost = me.isHost;
      }
    });
  }

  void _goToCountdownOnce(BuildContext context) {
    if (_hasNavigatedToCountdown || !mounted) return;
    _hasNavigatedToCountdown = true;
    // A sheet that is still open (the cup picker, invite friends) must not stay
    // on top of the countdown.
    Navigator.of(context).popUntil((route) => route is PageRoute);
    context.go(AppRoutes.roomCountdown(widget.roomId));
  }

  void _handleRoomFinishedOnce(BuildContext context) {
    if (_hasHandledFinishedRoom || !mounted) return;
    _hasHandledFinishedRoom = true;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    messenger.showSnackBar(
      SnackBar(
        content: Text(
          _isHost ? context.l10n.roomClosedNotice : context.l10n.hostClosedRoom,
        ),
        backgroundColor: AppColors.error,
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      // Leaving by hand meanwhile goes home by itself.
      if (mounted && !_isLeaving) router.go(AppRoutes.home);
    });
  }

  @override
  Widget build(BuildContext context) {
    return RoomLifecycleManager(
      roomId: widget.roomId,
      playerId: _currentPlayerId,
      isHost: _isHost,
      isOnlineMode: _isOnlineMode,
      onLeaving: () => _isLeaving = true,
      builder: (context, leave) => _buildScaffold(leave),
    );
  }

  void _onState(BuildContext context, RoomState state) {
    // The game may start while the leave is on its way.
    if (_isLeaving) return;
    _syncIdentity(state);
    _syncCup(state);
    if (state is RoomError) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.code),
      );
    }
    if (state is RoomDetailsLoaded && state.room.status == 'active') {
      _goToCountdownOnce(context);
    }
    // An Online room can be finished by the server while its host is away, so
    // the host goes home too. A Shared-Device host closed it on purpose.
    if (state is RoomDetailsLoaded &&
        state.room.status == 'finished' &&
        !_hasNavigatedToCountdown &&
        (!_isHost || state.room.gameMode == GameConstants.gameModeOnline)) {
      _handleRoomFinishedOnce(context);
    }
  }

  Widget _buildScaffold(VoidCallback leave) {
    // The blue stage starts behind the status bar, so the header carries the
    // inset instead of a SafeArea.
    final header = Padding(
      padding: EdgeInsets.only(top: MediaQuery.viewPaddingOf(context).top),
      child: WaitingRoomAppBar(onBack: leave),
    );
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: BlocConsumer<RoomCubit, RoomState>(
              listener: _onState,
              builder: (context, state) => _content(context, state, header),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, RoomState state, Widget header) {
    if (state is RoomDetailsLoaded) {
      final seats = state.players ?? const <Player>[];
      final player = _playerOf(seats);
      // A shared phone's other seats are not accounts and wear no frame.
      final players = state.room.gameMode == GameConstants.gameModeLocal
          ? sharedDeviceSeats(seats, widget.currentUserIdResolver())
          : seats;
      if (player != null) {
        final online = state.room.gameMode == GameConstants.gameModeOnline;
        return WaitingRoomBody(
          header: header,
          room: state.room,
          players: players,
          isHost: player.isHost,
          playersListBuilder: widget.playersListBuilder,
          myUserId: player.userId,
          onPlayerOptions: online && widget.reporting != null
              ? (other) => widget.reporting!.open(
                  context,
                  roomId: widget.roomId,
                  player: other,
                )
              : null,
          onInviteFriends: online && widget.createInviteFriendsCubit != null
              ? _openInviteFriends
              : null,
          cupSection:
              online && _cup.cubit != null && state.room.status == 'waiting'
              ? WaitingRoomCupSection(cubit: _cup.cubit!, isHost: player.isHost)
              : null,
          onStartGame: () =>
              context.read<RoomCubit>().startGameSession(widget.roomId),
        );
      }
    }
    return Column(
      children: [
        header,
        Expanded(
          child: Center(
            child: switch (state) {
              RoomLoading() => const CircularProgressIndicator(),
              RoomDetailsLoaded() => Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    context.l10n.syncingYourPlayer,
                    style: softText(context),
                  ),
                ],
              ),
              _ => Text(
                context.l10n.somethingWentWrong,
                style: softText(context),
              ),
            },
          ),
        ),
      ],
    );
  }
}
