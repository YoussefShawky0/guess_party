import 'dart:async';

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'invited_players_section.dart';
import 'players_list.dart';
import 'room_code_card.dart';
import 'share_room_button.dart';
import 'start_game_button.dart';

class WaitingRoomBody extends StatefulWidget {
  const WaitingRoomBody({
    super.key,
    required this.header,
    required this.room,
    required this.players,
    required this.isHost,
    required this.onStartGame,
    this.playersListBuilder,
    this.onInviteFriends,
    this.cupSection,
    this.onPlayerOptions,
    this.myUserId,
  });

  final Widget header;
  final Room room;
  final List<Player> players;
  final bool isHost;
  final VoidCallback onStartGame;
  final Widget Function(String roomId)? playersListBuilder;
  final VoidCallback? onInviteFriends;
  final Widget? cupSection;

  /// Online Mode only; see [PlayersList.onPlayerOptions].
  final void Function(Player player)? onPlayerOptions;
  final String? myUserId;

  @override
  State<WaitingRoomBody> createState() => _WaitingRoomBodyState();
}

class _WaitingRoomBodyState extends State<WaitingRoomBody> {
  Timer? _startCooldown;

  void _handleStartGame() {
    if (_startCooldown != null) return;
    setState(() {
      _startCooldown = Timer(const Duration(seconds: 3), () {
        setState(() => _startCooldown = null);
      });
    });
    widget.onStartGame();
  }

  @override
  void dispose() {
    _startCooldown?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final room = widget.room;
    final playersListBuilder = widget.playersListBuilder;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _WaitingStage(
                  header: widget.header,
                  code: room.roomCode,
                  onInviteFriends: widget.onInviteFriends,
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (playersListBuilder case final buildPlayers?)
                        SizedBox(height: 220, child: buildPlayers(room.id))
                      else
                        PlayersList(
                          room: room,
                          players: widget.players,
                          onPlayerOptions: widget.onPlayerOptions,
                          myUserId: widget.myUserId,
                        ),
                      if (widget.cupSection case final cup?) cup,
                      if (widget.isHost) const InvitedPlayersScope(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 20),
          child: widget.isHost
              ? StartGameButton(
                  onPressed: _handleStartGame,
                  isEnabled: _startCooldown == null,
                  playerCount: widget.players.length,
                )
              : Text(
                  l10n.waitingStageGuest,
                  textAlign: TextAlign.center,
                  style: softText(context),
                ),
        ),
      ],
    );
  }
}

class _WaitingStage extends StatelessWidget {
  const _WaitingStage({
    required this.header,
    required this.code,
    required this.onInviteFriends,
  });

  final Widget header;
  final String code;
  final VoidCallback? onInviteFriends;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? AppColors.stageTalk : colors.surface,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: header,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.waitingStageSendCode,
                  style: softText(context, size: 13, color: colors.textPrimary),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                RoomCodeCard(roomCode: code),
                const SizedBox(height: 13),
                Row(
                  spacing: 9,
                  children: [
                    Expanded(flex: 59, child: ShareRoomButton(roomCode: code)),
                    if (onInviteFriends != null)
                      Expanded(flex: 41, child: _inviteButton(context)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _inviteButton(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = GameTokens.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Theme(
      data: theme.copyWith(
        extensions: [
          AppColors.of(context),
          if (dark)
            tokens.copyWith(
              secondaryFace: AppColors.buttonSecondaryEdge,
              secondaryEdge: AppColors.buttonDisabledEdge,
            )
          else
            tokens,
        ],
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: GameButton(
          key: const Key('waiting-room-invite-friends'),
          variant: GameButtonVariant.secondary,
          size: GameButtonSize.md,
          label: context.l10n.waitingStageInvite,
          onPressed: onInviteFriends,
        ),
      ),
    );
  }
}
