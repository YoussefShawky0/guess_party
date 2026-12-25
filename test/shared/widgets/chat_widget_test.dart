import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/chat/domain/entities/chat_cursor.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/entities/chat_page.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/shared/widgets/chat_widget.dart';

void main() {
  testWidgets(
    'renders bounded chat page and sends messages through the cubit',
    (tester) async {
      final repository = WidgetFakeChatRepository(
        pages: const [ChatPage(messages: [], nextCursor: null)],
      );
      await tester.pumpWidget(chatHarness(repository));
      await tester.pumpAndSettle();

      expect(find.text('No messages yet'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'hello chat');
      await tester.tap(find.byType(IconButton));
      await tester.pumpAndSettle();

      expect(repository.sentContent, ['hello chat']);
    },
  );

  testWidgets('long-pressing another player message can mute that player', (
    tester,
  ) async {
    final repository = WidgetFakeChatRepository(
      pages: [
        ChatPage(
          messages: [
            chatMessage(
              'message-1',
              playerId: 'other-player',
              username: 'Other',
            ),
          ],
          nextCursor: null,
        ),
      ],
    );
    await tester.pumpWidget(chatHarness(repository));
    await tester.pumpAndSettle();
    await tester.longPress(find.text('hello'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mute this player'));
    await tester.pumpAndSettle();

    expect(repository.muteCalls, ['other-player:true']);
    expect(find.text('hello'), findsNothing);
  });

  testWidgets('older messages load from the end of the reversed list', (
    tester,
  ) async {
    final repository = WidgetFakeChatRepository(
      pages: [
        ChatPage(
          messages: [chatMessage('new', playerId: 'other-player')],
          nextCursor: ChatCursor(createdAt: DateTime.utc(2026), id: 'new'),
        ),
        ChatPage(
          messages: [
            chatMessage(
              'old',
              playerId: 'other-player',
              content: 'older one',
              createdAt: DateTime.utc(2025),
            ),
          ],
          nextCursor: null,
        ),
      ],
    );
    await tester.pumpWidget(chatHarness(repository));
    await tester.pumpAndSettle();

    expect(find.text('Load older messages'), findsOneWidget);
    await tester.tap(find.text('Load older messages'));
    await tester.pumpAndSettle();

    expect(find.text('older one'), findsOneWidget);
    expect(find.text('Load older messages'), findsNothing);
    // Oldest on top, newest at the bottom, next to the input.
    expect(
      tester.getTopLeft(find.text('older one')).dy,
      lessThan(tester.getTopLeft(find.text('hello')).dy),
    );
  });

  testWidgets(
    'muting the question sender removes the quote from a visible reply',
    (tester) async {
      final repository = WidgetFakeChatRepository(
        pages: [
          ChatPage(
            messages: [
              chatMessage(
                'question',
                playerId: 'karim',
                username: 'Karim',
                content: 'Original question',
                askedPlayerId: 'ali',
              ),
              chatMessage(
                'reply',
                playerId: 'ali',
                username: 'Ali',
                content: 'The reply',
                replyToId: 'question',
              ),
            ],
            nextCursor: null,
          ),
        ],
      );
      await tester.pumpWidget(chatHarness(repository));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-quote-reply')), findsOneWidget);
      await tester.longPress(find.byKey(const Key('chat-bubble-question')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Mute this player'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-quote-reply')), findsNothing);
      expect(find.text('The reply'), findsOneWidget);
    },
  );

  testWidgets('the hint text replaces the placeholder and no header shows', (
    tester,
  ) async {
    final repository = WidgetFakeChatRepository(
      pages: const [ChatPage(messages: [], nextCursor: null)],
    );
    await tester.pumpWidget(chatHarness(repository, hintText: 'Write a hint'));
    await tester.pumpAndSettle();

    expect(find.text('Write a hint'), findsOneWidget);
    expect(find.text('Type a message'), findsNothing);
    expect(find.text('Chat'), findsNothing);
  });
}

Widget chatHarness(ChatRepository repository, {String? hintText}) {
  return MaterialApp(
    theme: ThemeData(
      extensions: const <ThemeExtension<dynamic>>[AppColorsTheme.dark],
    ),
    home: Scaffold(
      body: RepositoryProvider<ChatRepository>.value(
        value: repository,
        child: ChatWidget(
          roomId: 'room-1',
          roundId: 'round-1',
          currentPlayerId: 'current-player',
          hintText: hintText,
        ),
      ),
    ),
  );
}

ChatMessage chatMessage(
  String id, {
  String playerId = 'current-player',
  String username = 'Current',
  String content = 'hello',
  DateTime? createdAt,
  String? askedPlayerId,
  String? replyToId,
}) {
  return ChatMessage(
    id: id,
    roomId: 'room-1',
    roundId: 'round-1',
    playerId: playerId,
    username: username,
    content: content,
    createdAt: createdAt ?? DateTime.utc(2026, 1, 1),
    askedPlayerId: askedPlayerId,
    replyToId: replyToId,
  );
}

class WidgetFakeChatRepository implements ChatRepository {
  WidgetFakeChatRepository({required List<ChatPage> pages})
    : _pages = QueueList(pages);

  final QueueList<ChatPage> _pages;
  final sentContent = <String>[];
  final muteCalls = <String>[];
  final _stream = StreamController<ChatMessage>();

  @override
  Future<ChatPage> getMessages({
    required String roomId,
    required String roundId,
    ChatCursor? before,
    int limit = 30,
  }) async {
    return _pages.removeFirst();
  }

  @override
  Future<void> reportMessage({
    required String messageId,
    required String reason,
  }) async {}

  @override
  Future<ChatMessage> sendMessage({
    required String roomId,
    required String roundId,
    required String content,
    String? askedPlayerId,
    String? replyToId,
  }) async {
    sentContent.add(content);
    return chatMessage('sent', username: 'Current');
  }

  @override
  Future<void> setMuted({
    required String roomId,
    required String playerId,
    required bool muted,
  }) async {
    muteCalls.add('$playerId:$muted');
  }

  @override
  Stream<ChatMessage> watchNewMessages({
    required String roomId,
    required String roundId,
    void Function()? onSubscribed,
  }) {
    onSubscribed?.call();
    return _stream.stream;
  }
}

class QueueList<T> {
  QueueList(Iterable<T> values) : _values = values.toList();

  final List<T> _values;

  T removeFirst() => _values.removeAt(0);
}
