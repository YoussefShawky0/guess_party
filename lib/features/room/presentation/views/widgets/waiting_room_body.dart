import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/features/room/presentation/views/widgets/invited_players_section.dart';
import 'package:guess_party/features/room/presentation/views/widgets/players_list.dart';
import 'package:guess_party/features/room/presentation/views/widgets/room_code_card.dart';
import 'package:guess_party/features/room/presentation/views/widgets/share_room_button.dart';
import 'package:guess_party/features/room/presentation/views/widgets/start_game_button.dart';

class WaitingRoomBody extends StatefulWidget {
  final String roomId;
  final String roomCode;
  final bool isHost;
  final int playerCount;
  final VoidCallback onStartGame;
  final Widget Function(String roomId)? playersListBuilder;

  /// Opens the "Invite friends" sheet. Null (Shared-Device Mode, or friends
  /// not available) hides the button.
  final VoidCallback? onInviteFriends;

  /// The cup this room plays for (Online Mode). It sits at the bottom of the
  /// players area, above Start, so that when it appears late no button moves.
  final Widget? cupSection;

  const WaitingRoomBody({
    super.key,
    required this.roomId,
    required this.roomCode,
    required this.isHost,
    required this.playerCount,
    required this.onStartGame,
    this.playersListBuilder,
    this.onInviteFriends,
    this.cupSection,
  });

  @override
  State<WaitingRoomBody> createState() => _WaitingRoomBodyState();
}

class _WaitingRoomBodyState extends State<WaitingRoomBody> {
  bool _isStarting = false;

  void _handleStartGame() {
    if (_isStarting) return;

    setState(() {
      _isStarting = true;
    });

    widget.onStartGame();

    // Reset after 3 seconds
    Future.delayed(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _isStarting = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? size.width * 0.15 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            RoomCodeCard(roomCode: widget.roomCode),
            SizedBox(height: isTablet ? 24 : 20),
            ShareRoomButton(roomCode: widget.roomCode),
            if (widget.onInviteFriends != null) ...[
              const SizedBox(height: 12),
              GameButton(
                key: const Key('waiting-room-invite-friends'),
                variant: GameButtonVariant.secondary,
                size: GameButtonSize.md,
                label: context.l10n.inviteFriendsButton,
                icon: const FaIcon(FontAwesomeIcons.userPlus),
                onPressed: widget.onInviteFriends,
              ),
            ],
            SizedBox(height: isTablet ? 32 : 24),
            if (widget.isHost) const InvitedPlayersScope(),
            // The cup section lives inside the area of the list, never next to
            // it: when it arrives late it takes room from the list (at most
            // half of it, and it scrolls if that is not enough), so it cannot
            // push anything off screen or move a button.
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) => Column(
                  children: [
                    Expanded(
                      child: widget.playersListBuilder != null
                          ? widget.playersListBuilder!(widget.roomId)
                          : PlayersList(roomId: widget.roomId),
                    ),
                    if (widget.cupSection != null)
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight: constraints.maxHeight / 2,
                        ),
                        child: SingleChildScrollView(child: widget.cupSection),
                      ),
                  ],
                ),
              ),
            ),
            if (widget.isHost) ...[
              SizedBox(height: isTablet ? 24 : 20),
              StartGameButton(
                roomId: widget.roomId,
                onPressed: _handleStartGame,
                isEnabled: !_isStarting,
                playerCount: widget.playerCount,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
