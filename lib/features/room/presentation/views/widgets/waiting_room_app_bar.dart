import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';

class WaitingRoomAppBar extends StatelessWidget {
  const WaitingRoomAppBar({
    super.key,
    required this.currentPlayerId,
    required this.roomId,
    required this.isHost,
    required this.roomCubit,
  });

  final String currentPlayerId;
  final String roomId;
  final bool isHost;
  final RoomCubit roomCubit;

  Future<void> _handleBackPress(BuildContext context) async {
    await roomCubit.leaveRoomSession(
      playerId: currentPlayerId,
      roomId: roomId,
      isHost: isHost,
    );
    if (context.mounted) context.go(AppRoutes.home);
  }

  @override
  Widget build(BuildContext context) => PageHeader(
    title: context.l10n.waitingStageTitle,
    // The light stage is the same colour as the default disc.
    buttonColor: Theme.of(context).brightness == Brightness.light
        ? AppColors.of(context).background
        : null,
    onBack: () => _handleBackPress(context),
  );
}
