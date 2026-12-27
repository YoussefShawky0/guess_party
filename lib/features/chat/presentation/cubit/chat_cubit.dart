import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_history.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  ChatCubit(this._repository) : super(const ChatInitial());

  final ChatRepository _repository;
  ChatHistoryWatch? _watch;
  String? _roomId;
  String? _roundId;

  int _generation = 0;

  Future<void> start({required String roomId, required String roundId}) async {
    if (isClosed) return;
    final generation = ++_generation;
    _roomId = roomId;
    _roundId = roundId;
    emit(const ChatLoading());
    await _cancelWatch();
    if (!_isCurrent(generation)) return;
    final pending = <ChatMessage>[];
    var interrupted = false;
    try {
      // The history snapshot starts once the server can deliver inserts.
      final watch = _watch = ChatHistoryWatch(
        _repository,
        roomId: roomId,
        roundId: roundId,
        onMessage: (message) {
          if (!_isCurrent(generation)) return;
          if (state is ChatLoading) {
            pending.add(message);
          } else {
            _handleRealtimeMessage(message);
          }
        },
        onInterrupted: () {
          if (!_isCurrent(generation)) return;
          interrupted = true;
          _showNotice(AppErrorCode.chatConnectionInterrupted);
        },
      );
      await watch.ready;
      if (!_isCurrent(generation)) return;
      final page = await _repository.getMessages(
        roomId: roomId,
        roundId: roundId,
      );
      if (!_isCurrent(generation)) return;
      emit(
        ChatLoaded(
          messages: mergeChatHistory(page.messages, pending),
          mutedPlayerIds: const {},
          nextCursor: page.nextCursor,
          messageCode: interrupted
              ? AppErrorCode.chatConnectionInterrupted
              : null,
        ),
      );
      pending.clear();
    } catch (_) {
      if (!_isCurrent(generation)) return;
      emit(const ChatFailure(AppErrorCode.chatLoadFailed));
      await _cancelWatch();
    }
  }

  bool _isCurrent(int generation) => !isClosed && generation == _generation;

  Future<void> loadOlder() async {
    final current = state;
    final roomId = _roomId;
    final roundId = _roundId;
    if (current is! ChatLoaded ||
        current.isLoadingOlder ||
        current.nextCursor == null ||
        roomId == null ||
        roundId == null) {
      return;
    }

    final generation = _generation;
    emit(current.copyWith(isLoadingOlder: true, clearErrorMessage: true));
    try {
      final page = await _repository.getMessages(
        roomId: roomId,
        roundId: roundId,
        before: current.nextCursor,
      );
      if (!_isCurrent(generation)) return;
      final latest = state as ChatLoaded;
      emit(
        latest.copyWith(
          messages: mergeChatHistory(
            page.messages.where(
              (m) => !latest.mutedPlayerIds.contains(m.playerId),
            ),
            latest.messages,
          ),
          nextCursor: page.nextCursor,
          clearNextCursor: page.nextCursor == null,
          isLoadingOlder: false,
        ),
      );
    } catch (_) {
      if (!_isCurrent(generation)) return;
      emit(
        (state as ChatLoaded).copyWith(
          isLoadingOlder: false,
          messageCode: AppErrorCode.chatLoadOlderFailed,
        ),
      );
    }
  }

  Future<bool> send(
    String content, {
    String? askedPlayerId,
    String? replyToId,
  }) async {
    final current = state;
    final roomId = _roomId;
    final roundId = _roundId;
    final trimmed = content.trim();
    if (current is! ChatLoaded ||
        current.isSending ||
        trimmed.isEmpty ||
        roomId == null ||
        roundId == null ||
        isClosed) {
      return false;
    }
    if (askedPlayerId != null && replyToId != null) {
      emit(current.copyWith(messageCode: AppErrorCode.invalidChatTarget));
      return false;
    }
    if (trimmed.length > 500) {
      emit(current.copyWith(messageCode: AppErrorCode.invalidChatContent));
      return false;
    }

    final generation = _generation;
    emit(current.copyWith(isSending: true, clearErrorMessage: true));
    try {
      final message = await _repository.sendMessage(
        roomId: roomId,
        roundId: roundId,
        content: trimmed,
        askedPlayerId: askedPlayerId,
        replyToId: replyToId,
      );
      if (!_isCurrent(generation)) return false;
      final latest = state as ChatLoaded;
      emit(
        latest.copyWith(
          messages: mergeChatHistory(latest.messages, [message]),
          isSending: false,
        ),
      );
      return true;
    } catch (error) {
      if (!_isCurrent(generation)) return false;
      emit(
        (state as ChatLoaded).copyWith(
          isSending: false,
          messageCode: _sendErrorCode(error),
        ),
      );
      return false;
    }
  }

  Future<void> setMuted({required String playerId, required bool muted}) async {
    final current = state;
    final roomId = _roomId;
    if (current is! ChatLoaded || roomId == null) return;

    final generation = _generation;
    try {
      await _repository.setMuted(
        roomId: roomId,
        playerId: playerId,
        muted: muted,
      );
      if (!_isCurrent(generation)) return;
      emit((state as ChatLoaded).withMute(playerId, muted: muted));
    } catch (_) {
      if (!_isCurrent(generation)) return;
      _showNotice(AppErrorCode.chatMuteFailed);
    }
  }

  Future<void> report({
    required String messageId,
    required String reason,
  }) async {
    final current = state;
    final trimmed = reason.trim();
    if (current is! ChatLoaded || trimmed.isEmpty) return;

    final generation = _generation;
    try {
      await _repository.reportMessage(messageId: messageId, reason: trimmed);
      if (!_isCurrent(generation)) return;
      _showNotice(AppErrorCode.reportSubmitted);
    } catch (_) {
      if (!_isCurrent(generation)) return;
      _showNotice(AppErrorCode.reportFailed);
    }
  }

  void acknowledgeMessage() {
    final current = state;
    if (current is ChatLoaded && current.messageCode != null) {
      emit(current.copyWith(clearErrorMessage: true));
    }
  }

  void _handleRealtimeMessage(ChatMessage message) {
    final current = state;
    if (current is! ChatLoaded ||
        current.mutedPlayerIds.contains(message.playerId)) {
      return;
    }
    emit(
      current.copyWith(messages: mergeChatHistory(current.messages, [message])),
    );
  }

  void _showNotice(AppErrorCode code) {
    final current = state;
    if (current is ChatLoaded) emit(current.copyWith(messageCode: code));
  }

  AppErrorCode _sendErrorCode(Object error) {
    final code = appErrorCodeFrom(error);
    return code == AppErrorCode.chatRateLimited ||
            code == AppErrorCode.invalidChatContent ||
            code == AppErrorCode.invalidChatTarget ||
            code == AppErrorCode.contentNotAllowed
        ? code
        : AppErrorCode.chatSendFailed;
  }

  Future<void> _cancelWatch() async {
    final watch = _watch;
    _watch = null;
    await watch?.cancel();
  }

  @override
  Future<void> close() async {
    ++_generation;
    await _cancelWatch();
    return super.close();
  }
}
