import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';

/// Mutes [playerId] for me in [roomId] through `set_player_muted`. Null when
/// it worked, else why not. The server keeps the mute, so it also holds for
/// the chat of a round that starts later.
Future<AppErrorCode?> muteRoomPlayer(
  ChatRepository repository, {
  required String roomId,
  required String playerId,
}) async {
  try {
    await repository.setMuted(roomId: roomId, playerId: playerId, muted: true);
    return null;
  } catch (_) {
    return AppErrorCode.chatMuteFailed;
  }
}
