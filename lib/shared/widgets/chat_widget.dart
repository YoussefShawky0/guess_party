import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/widgets/directional_fa_icon.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_state.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The chat of a round. It fills the height it is given: messages on top, the
/// input at the bottom. In the hints phase the input is also where hints are
/// written, so [hintText] can replace the default placeholder.
class ChatWidget extends StatelessWidget {
  final String roomId;
  final String roundId;
  final String currentPlayerId;

  /// Room players, to show each sender's avatar. A sender who is not in the
  /// list (for example someone who left) gets a letter avatar.
  final List<Player> players;
  final String? hintText;

  /// Tighter padding, for when the keyboard leaves little room.
  final bool compact;

  const ChatWidget({
    super.key,
    required this.roomId,
    required this.roundId,
    required this.currentPlayerId,
    this.players = const [],
    this.hintText,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      key: ValueKey('chat-$roomId-$roundId'),
      create: (context) =>
          ChatCubit(context.read<ChatRepository>())
            ..start(roomId: roomId, roundId: roundId),
      child: _ChatPanel(
        currentPlayerId: currentPlayerId,
        players: players,
        hintText: hintText,
        compact: compact,
      ),
    );
  }
}

class _ChatPanel extends StatefulWidget {
  final String currentPlayerId;
  final List<Player> players;
  final String? hintText;
  final bool compact;

  const _ChatPanel({
    required this.currentPlayerId,
    required this.players,
    required this.hintText,
    required this.compact,
  });

  @override
  State<_ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<_ChatPanel> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  // The list is reversed (newest at offset 0), so the latest messages stay in
  // view on first load and when the keyboard shrinks the list.
  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  Future<void> _sendMessage(ChatCubit cubit) async {
    final content = _messageController.text.trim();
    if (content.isEmpty) return;
    await cubit.send(content);
    if (!mounted) return;
    final state = cubit.state;
    if (state is ChatLoaded && state.messageCode == null) {
      _messageController.clear();
    }
  }

  Future<void> _showMessageActions(ChatCubit cubit, ChatMessage message) async {
    final isCurrentUser = message.playerId == widget.currentPlayerId;
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isCurrentUser)
              ListTile(
                leading: const Icon(Icons.volume_off),
                title: Text(context.l10n.mutePlayer),
                onTap: () => Navigator.of(sheetContext).pop('mute'),
              ),
            ListTile(
              leading: const Icon(Icons.flag_outlined),
              title: Text(context.l10n.reportMessage),
              onTap: () => Navigator.of(sheetContext).pop('report'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;

    if (action == 'mute') {
      await cubit.setMuted(playerId: message.playerId, muted: true);
      return;
    }

    final reason = await _askReportReason();
    if (!mounted || reason == null || reason.trim().isEmpty) return;
    await cubit.report(messageId: message.id, reason: reason);
  }

  Future<String?> _askReportReason() async {
    final controller = TextEditingController();
    try {
      return showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(context.l10n.reportMessage),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: dialogContext.l10n.reportReasonHint,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: Text(dialogContext.l10n.cancel),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              child: Text(dialogContext.l10n.submit),
            ),
          ],
        ),
      );
    } finally {
      controller.dispose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isTablet = size.width > 600;

    return BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (previous, current) {
        if (current is! ChatLoaded) return false;
        return current.messageCode != null ||
            (previous is ChatLoaded &&
                current.messages.length > previous.messages.length);
      },
      listener: (context, state) {
        if (state is! ChatLoaded) return;
        final code = state.messageCode;
        if (code != null) {
          final messenger = ScaffoldMessenger.of(context);
          messenger
            ..hideCurrentSnackBar()
            ..showSnackBar(
              SnackBar(
                content: Text(localizedErrorMessage(context.l10n, code)),
              ),
            );
          context.read<ChatCubit>().acknowledgeMessage();
        } else {
          _scrollToBottom();
        }
      },
      builder: (context, state) {
        final cubit = context.read<ChatCubit>();
        return Column(
          children: [
            Expanded(child: _buildMessages(context, state, cubit, isTablet)),
            _ChatInput(
              controller: _messageController,
              hintText: widget.hintText ?? context.l10n.typeMessage,
              compact: widget.compact,
              isSending: state is ChatLoaded && state.isSending,
              onSend: () => _sendMessage(cubit),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMessages(
    BuildContext context,
    ChatState state,
    ChatCubit cubit,
    bool isTablet,
  ) {
    if (state is ChatLoading || state is ChatInitial) {
      return Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (state is ChatFailure) {
      return Center(
        child: Text(
          localizedErrorMessage(context.l10n, state.code),
          style: TextStyle(color: AppColors.of(context).textSecondary),
        ),
      );
    }
    final loaded = state as ChatLoaded;
    if (loaded.messages.isEmpty) {
      return Center(
        child: Text(
          context.l10n.noMessages,
          style: TextStyle(color: AppColors.of(context).textSecondary),
        ),
      );
    }

    // Newest first: the list is reversed so it sticks to the input. The
    // "load older" row therefore comes last.
    final hasOlder = loaded.nextCursor != null;
    return ListView.builder(
      reverse: true,
      controller: _scrollController,
      padding: EdgeInsets.all(widget.compact ? 8 : 16),
      itemCount: loaded.messages.length + (hasOlder ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == loaded.messages.length) {
          return Center(
            child: TextButton(
              onPressed: loaded.isLoadingOlder ? null : cubit.loadOlder,
              child: Text(
                loaded.isLoadingOlder
                    ? context.l10n.loadingMessages
                    : context.l10n.loadOlderMessages,
              ),
            ),
          );
        }
        final message = loaded.messages[loaded.messages.length - 1 - index];
        final isCurrentUser = message.playerId == widget.currentPlayerId;

        return _MessageBubble(
          message: message,
          sender: widget.players
              .where((player) => player.id == message.playerId)
              .firstOrNull,
          isCurrentUser: isCurrentUser,
          isTablet: isTablet,
          onLongPress: () => _showMessageActions(cubit, message),
        );
      },
    );
  }
}

class _ChatInput extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final bool compact;
  final bool isSending;
  final VoidCallback onSend;

  const _ChatInput({
    required this.controller,
    required this.hintText,
    required this.compact,
    required this.isSending,
    required this.onSend,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(compact ? 8 : 12),
      decoration: BoxDecoration(color: AppColors.of(context).surfaceLight),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: controller,
              style: TextStyle(color: AppColors.of(context).textPrimary),
              decoration: InputDecoration(
                hintText: hintText,
                hintMaxLines: 1,
                hintStyle: TextStyle(color: AppColors.of(context).textMuted),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(24),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: AppColors.of(context).surface,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
              ),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => onSend(),
              minLines: 1,
              maxLines: 3,
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: isSending ? null : onSend,
            icon: isSending
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const DirectionalFaIcon(
                    FontAwesomeIcons.paperPlane,
                    size: 18,
                  ),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.of(context).textPrimary,
              padding: const EdgeInsets.all(12),
            ),
            tooltip: context.l10n.sendMessage,
          ),
        ],
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  static const double _avatarSize = 28;

  final ChatMessage message;

  /// The sender's room player, when still in the room.
  final Player? sender;
  final bool isCurrentUser;
  final bool isTablet;
  final VoidCallback onLongPress;

  const _MessageBubble({
    required this.message,
    required this.sender,
    required this.isCurrentUser,
    required this.isTablet,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final bubble = GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.7,
        ),
        decoration: BoxDecoration(
          color: isCurrentUser
              ? AppColors.primary
              : AppColors.of(context).surfaceLight,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isCurrentUser)
              Text(
                message.username,
                style: TextStyle(
                  color: AppColors.of(context).textSecondary,
                  fontWeight: FontWeight.bold,
                  fontSize: isTablet ? 13 : 12,
                ),
              ),
            if (!isCurrentUser) const SizedBox(height: 4),
            Text(
              message.content,
              style: TextStyle(
                color: AppColors.of(context).textPrimary,
                fontSize: isTablet ? 16 : 14,
              ),
            ),
          ],
        ),
      ),
    );

    return Align(
      alignment: isCurrentUser
          ? AlignmentDirectional.centerEnd
          : AlignmentDirectional.centerStart,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: isCurrentUser
            ? bubble
            : Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PlayerAvatar(
                    key: Key('chat-avatar-${message.id}'),
                    name: message.username,
                    size: _avatarSize,
                    avatarId: sender == null
                        ? null
                        : AvatarCatalog.resolve(
                            sender!.avatarId,
                            seed: sender!.userId,
                          ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(child: bubble),
                ],
              ),
      ),
    );
  }
}
