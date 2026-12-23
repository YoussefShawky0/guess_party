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

  /// Below this height the list of players would be squeezed to nothing, so
  /// everything above "Start" scrolls instead.
  static const double _minFixedHeight = 620;
  static const double _scrollingListHeight = 220;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;
    final minFixedHeight = MediaQuery.textScalerOf(
      context,
    ).scale(_minFixedHeight);

    final header = <Widget>[
      RoomCodeCard(roomCode: widget.roomCode),
      SizedBox(height: isTablet ? 24 : 16),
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
    ];
    final players = widget.playersListBuilder != null
        ? widget.playersListBuilder!(widget.roomId)
        : PlayersList(roomId: widget.roomId);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: isTablet ? size.width * 0.15 : 24,
          vertical: isTablet ? 24 : 16,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: constraints.maxHeight < minFixedHeight
                    ? _scrolling(header, players)
                    : _fixed(header, players, isTablet),
              ),
              if (widget.isHost) ...[
                SizedBox(height: isTablet ? 24 : 16),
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
      ),
    );
  }

  /// The cup section lives inside the area of the list: when it arrives late
  /// it takes room from the list (at most half of it), so no button moves.
  Widget _fixed(List<Widget> header, Widget players, bool isTablet) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ...header,
      SizedBox(height: isTablet ? 32 : 16),
      if (widget.isHost) const InvitedPlayersScope(),
      Expanded(
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              Expanded(child: players),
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
    ],
  );

  /// Small phones and large text. The cup comes before the list here, where it
  /// can be reached; only the list moves when it arrives.
  Widget _scrolling(List<Widget> header, Widget players) =>
      SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ...header,
            if (widget.cupSection != null) widget.cupSection!,
            const SizedBox(height: 16),
            if (widget.isHost) const InvitedPlayersScope(),
            SizedBox(height: _scrollingListHeight, child: players),
          ],
        ),
      );
}
