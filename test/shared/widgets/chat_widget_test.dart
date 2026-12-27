import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/chat/domain/entities/chat_cursor.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/entities/chat_page.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:guess_party/features/report/domain/repositories/report_repository.dart';
import 'package:guess_party/shared/widgets/chat_widget.dart';

import '../../helpers/report_fakes.dart';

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
    await tester.tap(find.text('Mute messages'));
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
      await tester.tap(find.text('Mute messages'));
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

  group('⋮ and the report sheet', () {
    testWidgets('others get a 48x48 ⋮ named after them, my message none', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      final repository = WidgetFakeChatRepository(
        pages: [
          ChatPage(
            messages: [
              chatMessage('mine'),
              chatMessage('theirs', playerId: 'other-player', username: 'Sara'),
            ],
            nextCursor: null,
          ),
        ],
      );
      await tester.pumpWidget(chatHarness(repository));
      await tester.pumpAndSettle();

      final options = find.byKey(const Key('chat-options-theirs'));
      expect(options, findsOneWidget);
      expect(find.byKey(const Key('chat-options-mine')), findsNothing);
      final size = tester.getSize(options);
      expect(size.width, greaterThanOrEqualTo(48));
      expect(size.height, greaterThanOrEqualTo(48));
      expect(tester.getSemantics(options).label, contains('Sara'));
      semantics.dispose();
    });

    testWidgets('long-pressing my own message opens nothing', (tester) async {
      final repository = WidgetFakeChatRepository(
        pages: [
          ChatPage(messages: [chatMessage('mine')], nextCursor: null),
        ],
      );
      await tester.pumpWidget(chatHarness(repository));
      await tester.pumpAndSettle();
      await tester.longPress(find.text('hello'));
      await tester.pumpAndSettle();

      expect(find.text('Mute messages'), findsNothing);
    });

    testWidgets('the ⋮ opens the same sheet and report names the message', (
      tester,
    ) async {
      final reports = FakeReportRepository();
      final repository = WidgetFakeChatRepository(
        pages: [
          ChatPage(
            messages: [chatMessage('theirs', playerId: 'other-player')],
            nextCursor: null,
          ),
        ],
      );
      await tester.pumpWidget(chatHarness(repository, reports: reports));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-options-theirs')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send a report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Spam or ads'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();

      expect(reports.reports, [
        (
          playerId: 'other-player',
          category: ReportCategory.spam,
          messageId: 'theirs',
        ),
      ]);
    });

    testWidgets('block removes their messages and the quotes of them', (
      tester,
    ) async {
      final reports = FakeReportRepository();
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
      await tester.pumpWidget(chatHarness(repository, reports: reports));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('chat-quote-reply')), findsOneWidget);

      await tester.longPress(find.byKey(const Key('chat-bubble-question')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();

      expect(reports.blocks, ['karim']);
      expect(find.text('Original question'), findsNothing);
      expect(find.byKey(const Key('chat-quote-reply')), findsNothing);
      expect(find.text('The reply'), findsOneWidget);
      expect(find.text('Blocked: \u2068Karim\u2069'), findsOneWidget);
    });

    testWidgets('a block the server refused removes nothing', (tester) async {
      final reports = FakeReportRepository()
        ..blockFailure = AppErrorCode.featureUnavailable;
      final repository = WidgetFakeChatRepository(
        pages: [
          ChatPage(
            messages: [chatMessage('theirs', playerId: 'other-player')],
            nextCursor: null,
          ),
        ],
      );
      await tester.pumpWidget(chatHarness(repository, reports: reports));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-options-theirs')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();

      expect(find.text('hello'), findsOneWidget);
      expect(find.text("This isn't available yet."), findsOneWidget);
    });

    testWidgets(
      'the sheet closes with the chat when the round moves to voting, so '
      'the vote is never covered',
      (tester) async {
        final repository = WidgetFakeChatRepository(
          pages: [
            ChatPage(
              messages: [chatMessage('theirs', playerId: 'other-player')],
              nextCursor: null,
            ),
          ],
        );
        final inChat = ValueNotifier(true);
        addTearDown(inChat.dispose);
        var votes = 0;
        await tester.pumpWidget(
          RepositoryProvider<GameFeedback>.value(
            value: SilentGameFeedback(),
            child: MaterialApp(
              theme: AppTheme.darkTheme,
              home: Scaffold(
                body: MultiRepositoryProvider(
                  providers: [
                    RepositoryProvider<ChatRepository>.value(value: repository),
                    RepositoryProvider<ReportRepository>.value(
                      value: FakeReportRepository(),
                    ),
                  ],
                  child: ValueListenableBuilder<bool>(
                    valueListenable: inChat,
                    builder: (_, chat, _) => chat
                        ? const ChatWidget(
                            roomId: 'room-1',
                            roundId: 'round-1',
                            currentPlayerId: 'current-player',
                          )
                        : Align(
                            alignment: Alignment.bottomCenter,
                            child: TextButton(
                              onPressed: () => votes++,
                              child: const Text('Vote'),
                            ),
                          ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('chat-options-theirs')));
        await tester.pumpAndSettle();
        expect(find.text('Mute messages'), findsOneWidget);

        inChat.value = false;
        await tester.pumpAndSettle();

        expect(find.text('Mute messages'), findsNothing);
        await tester.tap(find.text('Vote'));
        expect(votes, 1);
      },
    );
  });
}

Widget chatHarness(
  ChatRepository repository, {
  String? hintText,
  ReportRepository? reports,
}) {
  return MaterialApp(
    theme: ThemeData(
      extensions: const <ThemeExtension<dynamic>>[AppColorsTheme.dark],
    ),
    home: Scaffold(
      body: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<ChatRepository>.value(value: repository),
          RepositoryProvider<ReportRepository>.value(
            value: reports ?? FakeReportRepository(),
          ),
        ],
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
