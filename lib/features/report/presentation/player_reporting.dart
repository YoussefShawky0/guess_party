import 'package:flutter/widgets.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/mute_room_player.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/features/report/presentation/widgets/player_actions_sheet.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

/// Opens the mute / report / block sheet for a [Player] of an Online room,
/// outside the chat (waiting room and Game Over).
class PlayerReporting {
  const PlayerReporting({required this.reports, required this.chat});

  final ReportRepository reports;
  final ChatRepository chat;

  /// Whether [player] may get a ⋮ at all: someone else, with an account.
  static bool canOpen(Player player, {required String? myUserId}) =>
      player.userId.isNotEmpty && player.userId != myUserId;

  Future<void> open(
    BuildContext context, {
    required String roomId,
    required Player player,
    VoidCallback? onBlocked,
  }) => showPlayerActionsSheet(
    context,
    target: (
      playerId: player.id,
      name: player.username,
      avatarId: AvatarCatalog.resolve(player.avatarId, seed: player.userId),
    ),
    repository: reports,
    onMute: () => muteRoomPlayer(chat, roomId: roomId, playerId: player.id),
    onBlocked: onBlocked ?? () {},
  );
}
