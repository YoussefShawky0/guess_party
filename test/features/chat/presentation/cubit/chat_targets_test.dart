import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/chat/domain/entities/chat_cursor.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/entities/chat_page.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:guess_party/features/chat/presentation/cubit/chat_state.dart';

import '../../../../helpers/online_round_helpers.dart';

void main() {
  late _ControlledChat repository;
  late ChatCubit cubit;
  ChatLoaded loaded() => cubit.state as ChatLoaded;

  setUp(() {
    repository = _ControlledChat();
    cubit = ChatCubit(repository);
  });

  tearDown(() async {
    await cubit.close();
    await repository.incoming.close();
  });

  Future<void> start({
    List<ChatMessage> messages = const [],
    ChatCursor? nextCursor,
  }) async {
    final starting = cubit.start(roomId: 'room-1', roundId: 'round-1');
    await pumpEventQueue();
    repository.subscribed!();
    repository.history.complete(
      ChatPage(messages: messages, nextCursor: nextCursor),
    );
    await starting;
  }

  test(
    'waits for the subscription, then merges inserts during history',
    () async {
      final starting = cubit.start(roomId: 'room-1', roundId: 'round-1');
      await pumpEventQueue();
      expect(repository.historyRequested, isFalse);
      repository.subscribed!();
      await pumpEventQueue();
      expect(repository.historyRequested, isTrue);

      final overlap = chatMessageFrom(
        'm2',
        'p1',
        'Karim',
        'Overlap',
        asked: 'p0',
      );
      final incoming = chatMessageFrom('m3', 'p2', 'Ali', 'New', reply: 'm2');
      repository.incoming.add(overlap);
      repository.incoming.add(incoming);
      await pumpEventQueue();
      repository.history.complete(
        ChatPage(
          messages: [overlap, chatMessageFrom('m1', 'p0', 'Me', 'History')],
          nextCursor: null,
        ),
      );
      await starting;
      expect(loaded().messages.map((m) => m.id), ['m1', 'm2', 'm3']);
      expect(loaded().messages.last.replyToId, 'm2');
    },
  );

  test(
    'pagination merges with realtime, send and mute during the request',
    () async {
      final first = chatMessageFrom('m2', 'p0', 'Me', 'First page');
      await start(
        messages: [first],
        nextCursor: ChatCursor(createdAt: first.createdAt, id: first.id),
      );
      final paging = cubit.loadOlder();
      repository.incoming.add(chatMessageFrom('m3', 'p1', 'Karim', 'New'));
      expect(await cubit.mute('p2'), isNull);
      expect(await cubit.send('During pagination'), isTrue);
      repository.older.complete(
        ChatPage(
          messages: [
            chatMessageFrom('m0', 'p2', 'Ali', 'Muted'),
            chatMessageFrom('m1', 'p1', 'Karim', 'Old'),
          ],
          nextCursor: null,
        ),
      );
      await paging;
      expect(loaded().messages.map((m) => m.id), ['m1', 'm2', 'm3', 'sent-1']);
      expect(loaded().mutedPlayerIds, {'p2'});
      expect(loaded().nextCursor, isNull);
    },
  );

  test('a block drops what is shown and ignores pages and events that come '
      'later, even after an unmute', () async {
    final first = chatMessageFrom('m2', 'p0', 'Me', 'First page');
    await start(
      messages: [first, chatMessageFrom('m3', 'p2', 'Ali', 'Before')],
      nextCursor: ChatCursor(createdAt: first.createdAt, id: first.id),
    );
    final paging = cubit.loadOlder();

    cubit.block('p2');
    repository.incoming.add(chatMessageFrom('m4', 'p2', 'Ali', 'Live'));
    repository.incoming.add(chatMessageFrom('m5', 'p1', 'Karim', 'Kept'));
    repository.older.complete(
      ChatPage(
        messages: [
          chatMessageFrom('m0', 'p2', 'Ali', 'Late page'),
          chatMessageFrom('m1', 'p1', 'Karim', 'Old'),
        ],
        nextCursor: null,
      ),
    );
    await paging;
    await pumpEventQueue();

    expect(loaded().messages.map((m) => m.id), ['m1', 'm2', 'm5']);
    expect(loaded().blockedPlayerIds, {'p2'});

    // A block is not a mute: unmuting never brings the messages back.
    expect(await cubit.mute('p2'), isNull);
    expect(loaded().withMute('p2', muted: false).hides('p2'), isTrue);
  });

  test('a failed mute reports the reason and changes nothing', () async {
    repository.muteFails = true;
    await start(messages: [chatMessageFrom('m1', 'p2', 'Ali', 'Hi')]);

    expect(await cubit.mute('p2'), AppErrorCode.chatMuteFailed);
    expect(loaded().mutedPlayerIds, isEmpty);
    expect(loaded().messages, hasLength(1));
  });

  test(
    'sends either an ask or a reply and rejects a conflicting target',
    () async {
      await start();
      expect(await cubit.send('  Question  ', askedPlayerId: 'p1'), isTrue);
      expect(await cubit.send('Answer', replyToId: 'm1'), isTrue);
      expect(
        await cubit.send('Invalid', askedPlayerId: 'p1', replyToId: 'm1'),
        isFalse,
      );
      expect(repository.sent, ['Question', 'Answer']);
      expect(repository.targets, [
        (asked: 'p1', reply: null),
        (asked: null, reply: 'm1'),
      ]);
      expect(loaded().messages.first.askedPlayerId, 'p1');
      expect(loaded().messages.last.replyToId, 'm1');
      expect(loaded().messageCode, AppErrorCode.invalidChatTarget);
    },
  );

  test(
    'failed send returns false and retains the server validation notice',
    () async {
      await start();
      repository.sendError = Exception('INVALID_CHAT_TARGET');
      expect(await cubit.send('Question', askedPlayerId: 'p1'), isFalse);
      expect(loaded().isSending, isFalse);
      expect(loaded().messages, isEmpty);
      expect(loaded().messageCode, AppErrorCode.invalidChatTarget);
    },
  );
}

class _ControlledChat extends FakeChatRepository {
  final history = Completer<ChatPage>();
  final older = Completer<ChatPage>();
  void Function()? subscribed;
  bool historyRequested = false;

  @override
  Future<ChatPage> getMessages({
    required String roomId,
    required String roundId,
    ChatCursor? before,
    int limit = 30,
  }) {
    if (before != null) return older.future;
    historyRequested = true;
    return history.future;
  }

  @override
  Stream<ChatMessage> watchNewMessages({
    required String roomId,
    required String roundId,
    void Function()? onSubscribed,
  }) {
    subscribed = onSubscribed;
    return incoming.stream;
  }
}
