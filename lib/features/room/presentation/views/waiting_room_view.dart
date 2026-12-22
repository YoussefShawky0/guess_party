import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/invite_friends_sheet.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';

import 'widgets/room_lifecycle_manager.dart';
import 'widgets/waiting_room_app_bar.dart';
import 'widgets/waiting_room_body.dart';

class WaitingRoomView extends StatefulWidget {
  final String roomId;
  final String? Function() currentUserIdResolver;
  final Widget Function(String roomId)? playersListBuilder;

  /// Builds the cubit behind "Invite friends". Used only for Online rooms; the
  /// view creates it on first use, keeps it for the whole visit (so the
  /// "Invited" marks survive closing the sheet) and closes it.
  final InviteFriendsCubit Function()? createInviteFriendsCubit;

  const WaitingRoomView({
    super.key,
    required this.roomId,
    required this.currentUserIdResolver,
    this.playersListBuilder,
    this.createInviteFriendsCubit,
  });

  @override
  State<WaitingRoomView> createState() => _WaitingRoomViewState();
}

class _WaitingRoomViewState extends State<WaitingRoomView> {
  String? _currentPlayerId;
  bool? _isHost;
  bool _hasNavigatedToCountdown = false;
  bool _hasHandledFinishedRoom = false;
  InviteFriendsCubit? _inviteFriendsCubit;

  @override
  void dispose() {
    _inviteFriendsCubit?.close();
    super.dispose();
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

  void _updatePlayerInfo(String playerId, bool isHost) {
    setState(() {
      _currentPlayerId = playerId;
      _isHost = isHost;
    });
  }

  void _goToCountdownOnce(BuildContext context) {
    if (_hasNavigatedToCountdown || !mounted) {
      return;
    }

    _hasNavigatedToCountdown = true;
    context.go(AppRoutes.roomCountdown(widget.roomId));
  }

  void _handleRoomFinishedOnce(BuildContext context) {
    if (_hasHandledFinishedRoom || !mounted) {
      return;
    }

    _hasHandledFinishedRoom = true;

    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);

    messenger.showSnackBar(
      SnackBar(
        content: Text(context.l10n.hostClosedRoom),
        backgroundColor: AppColors.error,
      ),
    );

    Future.delayed(const Duration(seconds: 2), () {
      if (mounted) {
        router.go(AppRoutes.home);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return RoomLifecycleManager(
      roomId: widget.roomId,
      onPlayerIdentified: _updatePlayerInfo,
      child: _buildScaffold(),
    );
  }

  Widget _buildScaffold() {
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      appBar: WaitingRoomAppBar(
        currentPlayerId: _currentPlayerId ?? '',
        roomId: widget.roomId,
        isHost: _isHost ?? false,
        roomCubit: context.read<RoomCubit>(),
      ),
      // The background sits outside the BlocConsumer so realtime room updates
      // never rebuild it.
      body: AnimatedGameBackground(
        child: BlocConsumer<RoomCubit, RoomState>(
          listener: (context, state) {
            if (state is RoomError) {
              ErrorSnackBar.show(
                context,
                localizedErrorMessage(context.l10n, state.code),
              );
            }

            if (state is RoomDetailsLoaded && state.room.status == 'active') {
              _goToCountdownOnce(context);
            }

            if (state is RoomDetailsLoaded &&
                state.room.status == 'finished' &&
                _isHost != true) {
              _handleRoomFinishedOnce(context);
            }
          },
          builder: (context, state) {
            if (state is RoomLoading) {
              return Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }

            if (state is RoomDetailsLoaded) {
              final currentUserId = widget.currentUserIdResolver();
              final players = state.players ?? [];

              // Find current player safely - avoid firstWhere type mismatch
              Player? currentPlayer;
              if (players.isNotEmpty && currentUserId != null) {
                // Use loop instead of firstWhere to avoid Player/PlayerModel generic issue
                for (final player in players) {
                  if (player.userId == currentUserId) {
                    currentPlayer = player;
                    break;
                  }
                }
              }

              if (currentUserId == null || currentPlayer == null) {
                return Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircularProgressIndicator(color: AppColors.primary),
                      const SizedBox(height: 16),
                      Text(
                        context.l10n.syncingYourPlayer,
                        style: TextStyle(
                          color: AppColors.of(context).textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }

              // Update player info for lifecycle management
              if (_currentPlayerId == null) {
                final playerId = currentPlayer.id;
                final isHost = currentPlayer.isHost;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  _updatePlayerInfo(playerId, isHost);
                });
              }

              final isHost =
                  currentPlayer.isHost && currentPlayer.userId == currentUserId;
              final playerCount = players.length;

              return WaitingRoomBody(
                roomId: widget.roomId,
                roomCode: state.room.roomCode,
                isHost: isHost,
                playerCount: playerCount,
                playersListBuilder: widget.playersListBuilder,
                onInviteFriends:
                    widget.createInviteFriendsCubit != null &&
                        state.room.gameMode == GameConstants.gameModeOnline
                    ? _openInviteFriends
                    : null,
                onStartGame: () {
                  context.read<RoomCubit>().startGameSession(widget.roomId);
                },
              );
            }

            return Center(child: Text(context.l10n.somethingWentWrong));
          },
        ),
      ),
    );
  }
}
