import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_questions.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_state.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_message_list.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_player_row.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_prompt.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/features/report/presentation/widgets/player_actions_sheet.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/widgets/chat_input.dart';

class ChatWidget extends StatelessWidget {
  const ChatWidget({
    super.key,
    required this.roomId,
    required this.roundId,
    required this.currentPlayerId,
    this.players = const [],
    this.participantIds = const {},
    this.hintText,
    this.compact = false,
    this.stageBuilder,
  });

  final String roomId;
  final String roundId;
  final String currentPlayerId;
  final List<Player> players;
  final Set<String> participantIds;
  final String? hintText;
  final bool compact;
  final Widget Function(Widget? playerRow)? stageBuilder;

  @override
  Widget build(BuildContext context) => BlocProvider(
    key: ValueKey('chat-$roomId-$roundId'),
    create: (context) =>
        ChatCubit(context.read<ChatRepository>())
          ..start(roomId: roomId, roundId: roundId),
    child: _ChatPanel(chat: this),
  );
}

class _ChatPanel extends StatefulWidget {
  const _ChatPanel({required this.chat});

  final ChatWidget chat;

  @override
  State<_ChatPanel> createState() => _ChatPanelState();
}

class _ChatPanelState extends State<_ChatPanel> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final _questions = ChatQuestions();
  final _sheet = PlayerActionsHandle();
  String? _askedPlayerId;

  @override
  void dispose() {
    // The round moved on (to voting, say): the sheet would cover the vote.
    _sheet.close();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _followNewMessages() {
    if (!_scrollController.hasClients || _scrollController.offset > 48) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      if (MediaQuery.disableAnimationsOf(context)) {
        _scrollController.jumpTo(0);
      } else {
        _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(
    ChatCubit cubit,
    Player? asked,
    ChatMessage? pinned,
  ) async {
    final draft = _messageController.text;
    final reply = asked == null ? pinned?.id : null;
    final sent = await cubit.send(
      draft,
      askedPlayerId: asked?.id,
      replyToId: reply,
    );
    if (!mounted || !sent) return;
    if (_messageController.text == draft) _messageController.clear();
    setState(() {
      if (asked != null) _askedPlayerId = null;
      if (reply != null) _questions.dismiss(reply);
    });
    _followNewMessages();
  }

  void _showMessageActions(ChatCubit cubit, ChatMessage message) {
    if (message.playerId == widget.chat.currentPlayerId) return;
    Player? sender;
    for (final player in widget.chat.players) {
      if (player.id == message.playerId) sender = player;
    }
    unawaited(
      showPlayerActionsSheet(
        context,
        target: (
          playerId: message.playerId,
          name: message.username,
          avatarId: sender == null
              ? null
              : AvatarCatalog.resolve(sender.avatarId, seed: sender.userId),
        ),
        messageId: message.id,
        handle: _sheet,
        repository: context.read<ReportRepository>(),
        onMute: () => cubit.mute(message.playerId),
        onBlocked: () => cubit.block(message.playerId),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final chat = widget.chat;
    final cubit = context.read<ChatCubit>();
    final l10n = context.l10n;
    final players = {for (final player in chat.players) player.id: player};
    final others = chat.players
        .where(
          (p) =>
              p.id != chat.currentPlayerId &&
              chat.participantIds.contains(p.id),
        )
        .toList();

    return BlocConsumer<ChatCubit, ChatState>(
      listenWhen: (previous, current) =>
          current is ChatLoaded &&
          current.messageCode != null &&
          (previous is! ChatLoaded ||
              current.messageCode != previous.messageCode),
      listener: (context, current) {
        if (current is! ChatLoaded) return;
        final code = current.messageCode;
        if (code == null) return;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(content: Text(localizedErrorMessage(l10n, code))),
          );
        cubit.acknowledgeMessage();
      },
      builder: (context, state) {
        final loaded = state is ChatLoaded ? state : null;
        final sending = loaded?.isSending ?? false;
        final unanswered = ChatQuestions.unanswered(loaded?.messages ?? []);
        final pinned = _questions.pinned(unanswered, chat.currentPlayerId);
        final asked = players[_askedPlayerId];
        final reply = asked == null ? pinned : null;
        final row = chat.compact || others.isEmpty || chat.stageBuilder == null
            ? null
            : ChatPlayerRow(
                players: others,
                selectedId: asked?.id,
                waitingIds: {
                  for (final message in unanswered) message.askedPlayerId!,
                },
                onSelect: sending
                    ? null
                    : (player) => setState(() {
                        _askedPlayerId = asked?.id == player.id
                            ? null
                            : player.id;
                      }),
              );
        final stage = chat.stageBuilder?.call(row);
        return ColoredBox(
          color: AppColors.of(context).background,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stage != null) stage,
              Expanded(
                child: ChatMessageList(
                  state: state,
                  controller: _scrollController,
                  players: players,
                  currentPlayerId: chat.currentPlayerId,
                  loadOlder: cubit.loadOlder,
                  onMessageActions: (message) =>
                      _showMessageActions(cubit, message),
                  compact: chat.compact,
                ),
              ),
              ChatInput(
                controller: _messageController,
                hintText: asked != null
                    ? l10n.chatWriteQuestion
                    : reply != null
                    ? l10n.chatWriteAnswer(reply.username)
                    : chat.hintText ?? l10n.typeMessage,
                compact: chat.compact,
                isSending: sending,
                onSend: () => _send(cubit, asked, pinned),
                prompt: _prompt(asked, reply, sending, players),
              ),
            ],
          ),
        );
      },
    );
  }

  ChatPrompt? _prompt(
    Player? asked,
    ChatMessage? reply,
    bool sending,
    Map<String, Player> players,
  ) {
    final l10n = context.l10n;
    if (asked != null) {
      return ChatPrompt(
        player: asked,
        name: asked.username,
        title: l10n.chatAsking(asked.username),
        onClose: sending ? null : () => setState(() => _askedPlayerId = null),
        compact: widget.chat.compact,
      );
    }
    if (reply == null) return null;
    return ChatPrompt(
      player: players[reply.playerId],
      name: reply.username,
      title: l10n.chatWaitingForAnswer(reply.username),
      question: reply.content,
      onClose: sending
          ? null
          : () => setState(() => _questions.dismiss(reply.id)),
      compact: widget.chat.compact,
    );
  }
}
