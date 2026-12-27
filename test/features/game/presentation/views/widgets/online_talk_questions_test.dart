import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_player_row.dart';
import 'package:guess_party/features/game/presentation/views/widgets/online_game_content.dart';

import '../../../../../helpers/game_ui_helpers.dart';
import '../../../../../helpers/online_round_helpers.dart';

final _send = find.byKey(const Key('chat-send'));
final _close = find.byKey(const Key('chat-close-prompt'));
final _row = find.byKey(const Key('chat-player-row'));

Finder _seat(int n) => find.byKey(ValueKey('chat-seat-p$n'));

Widget _app(
  FakeChatRepository chat, {
  String language = 'en',
  double scale = 1,
  String roundId = 'round-1',
}) {
  final names = [
    'Me',
    'Karim',
    'Ali',
    'Mona',
    'Hassan',
    'Mazen',
    'Youssef',
    'Omar',
  ];
  final state = onlineLoaded(
    round: onlineRound(id: roundId, required: 8),
    playerCount: names.length,
    players: [
      for (final (i, name) in names.indexed)
        Player(
          id: 'p$i',
          roomId: 'room-1',
          userId: 'u$i',
          username: name,
          score: 0,
          isHost: false,
        ),
    ],
  );
  return onlineRoundApp(
    cubit: FakeGameCubit(state),
    chat: chat,
    locale: Locale(language),
    textScale: scale,
    child: OnlineGameContent(
      state: state,
      currentPlayer: state.gameState.players.first,
      isFinalizingVoting: false,
      onPhaseTimeUp: () {},
      onSkipHints: () {},
      onSkipVoting: () {},
      onShowResults: () {},
      onNextRound: () {},
      onGameEnd: () {},
      onVote: (_) {},
      onLeave: () {},
    ),
  );
}

Future<void> _pump(WidgetTester tester) async {
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 250));
}

void main() {
  setUpAll(loadGameFonts);

  for (final rtl in [false, true]) {
    testWidgets('blocked chat keeps the ${rtl ? 'Arabic' : 'English'} draft', (
      tester,
    ) async {
      useScreen(tester, const Size(360, 770));
      final chat = FakeChatRepository()
        ..sendError = Exception('CONTENT_NOT_ALLOWED');
      addTearDown(chat.incoming.close);
      await tester.pumpWidget(_app(chat, language: rtl ? 'ar' : 'en'));
      await _pump(tester);

      final input = find.byType(TextField);
      await tester.enterText(input, 'Keep this draft');
      await tester.tap(_send);
      await _pump(tester);

      expect(
        tester.widget<TextField>(input).controller!.text,
        'Keep this draft',
      );
      expect(
        find.text(
          rtl
              ? 'غيّر الكلام وجرّب تاني.'
              : 'Please change the wording and try again.',
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      'player row and question bubbles follow ${rtl ? 'RTL' : 'LTR'}',
      (tester) async {
        useScreen(tester, const Size(360, 770));
        final chat = FakeChatRepository(
          messages: [
            chatMessageFrom(
              'incoming',
              'p1',
              'Karim',
              'A question for Ali',
              asked: 'p2',
            ),
            chatMessageFrom(
              'reply',
              'p2',
              'Ali',
              'The answer',
              reply: 'incoming',
            ),
            chatMessageFrom(
              'orphan',
              'p3',
              'Mona',
              'Another answer',
              reply: 'missing',
            ),
          ],
        );
        addTearDown(chat.incoming.close);
        await tester.pumpWidget(_app(chat, language: rtl ? 'ar' : 'en'));
        await _pump(tester);

        final first = tester.getRect(_seat(1));
        final second = tester.getRect(_seat(2));
        final fifth = tester.getRect(_seat(5));
        final viewport = tester.getRect(_row);
        expect(_seat(0), findsNothing);
        expect(
          rtl ? first.left > second.left : first.left < second.left,
          isTrue,
        );
        expect(
          rtl ? fifth.left < viewport.left : fifth.right > viewport.right,
          isTrue,
        );
        expect(first.height, greaterThanOrEqualTo(48));
        expect(
          find.text(rtl ? 'Karim بيسأل Ali' : 'Karim asks Ali'),
          findsOneWidget,
        );
        expect(find.byKey(const Key('chat-quote-reply')), findsOneWidget);
        expect(find.byKey(const Key('chat-quote-orphan')), findsNothing);

        await tester.tap(_seat(2));
        await _pump(tester);
        expect(find.text(rtl ? 'بتسأل Ali' : 'Asking Ali'), findsOneWidget);
        final selected = tester.widget<ChatRingedFace>(
          find.descendant(of: _seat(2), matching: find.byType(ChatRingedFace)),
        );
        expect(selected.size, 56);
        expect(selected.ring, AppColors.rewardGold);
        final dimmed = tester.widget<Opacity>(
          find.descendant(of: _seat(1), matching: find.byType(Opacity)).first,
        );
        expect(dimmed.opacity, 0.5);
        await tester.tap(_seat(2));
        await _pump(tester);
        expect(_close, findsNothing);

        await tester.tap(_seat(2));
        await tester.enterText(find.byType(TextField), 'New question');
        await tester.tap(_send);
        await _pump(tester);
        expect(chat.targets.single, (asked: 'p2', reply: null));
        expect(_close, findsNothing);
        expect(find.byKey(const Key('chat-waiting-p2')), findsOneWidget);

        final bubble = tester.widget<Container>(
          find.byKey(const Key('chat-bubble-sent-1')),
        );
        expect(
          (bubble.decoration! as BoxDecoration).border,
          Border.all(color: AppColors.rewardGold, width: 2.5),
        );
        expect(find.text(rtl ? 'سؤالك لAli' : 'You asked Ali'), findsOneWidget);
        await tester.drag(_row, Offset(rtl ? 245 : -245, 0));
        await _pump(tester);
        expect(tester.getRect(_seat(7)).overlaps(viewport), isTrue);
      },
    );
  }

  testWidgets(
    'pinned questions survive new arrivals, asking, dismissal and failure',
    (tester) async {
      useScreen(tester, const Size(360, 770));
      final first = chatMessageFrom(
        'first',
        'p1',
        'Karim',
        'First question',
        asked: 'p0',
      );
      final second = chatMessageFrom(
        'second',
        'p2',
        'Ali',
        'Second question',
        asked: 'p0',
        createdAt: DateTime.utc(2031),
      );
      final lateOlder = chatMessageFrom(
        'late',
        'p3',
        'Mona',
        'Delayed insert',
        asked: 'p0',
        createdAt: DateTime.utc(2029),
      );
      final chat = FakeChatRepository(messages: [second, first]);
      addTearDown(chat.incoming.close);
      await tester.pumpWidget(_app(chat));
      await _pump(tester);

      expect(find.text('Karim is waiting for your answer'), findsOneWidget);
      expect(find.text('Write your answer to Karim'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'Keep this draft');
      chat.incoming.add(lateOlder);
      await _pump(tester);
      expect(find.text('Karim is waiting for your answer'), findsOneWidget);
      expect(find.text('Keep this draft'), findsOneWidget);

      await tester.tap(_seat(2));
      await _pump(tester);
      expect(find.text('Asking Ali'), findsOneWidget);
      chat.sendError = Exception('INVALID_CHAT_TARGET');
      await tester.tap(_send);
      await _pump(tester);
      expect(chat.targets.last, (asked: 'p2', reply: null));
      expect(find.text('Asking Ali'), findsOneWidget);
      expect(find.text('Keep this draft'), findsOneWidget);
      expect(
        find.text('That player or question is no longer available.'),
        findsOneWidget,
      );

      await tester.tap(_close);
      await _pump(tester);
      expect(find.text('Karim is waiting for your answer'), findsOneWidget);
      await tester.tap(_close);
      await _pump(tester);
      expect(find.text('Mona is waiting for your answer'), findsOneWidget);
      chat.sendError = null;
      await tester.tap(_send);
      await _pump(tester);
      expect(chat.targets.last, (asked: null, reply: 'late'));
      expect(
        find.text('Keep this draft'),
        findsOneWidget,
      ); // The sent bubble owns this text now.
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller!.text,
        isEmpty,
      );
      expect(find.text('Ali is waiting for your answer'), findsOneWidget);
      await tester.tap(_close);
      await _pump(tester);
      expect(_close, findsNothing);

      chat.incoming.add(first);
      await _pump(tester);
      expect(_close, findsNothing);
    },
  );

  for (final rtl in [false, true]) {
    testWidgets(
      'pinned reply and a visible message above a 300 px keyboard at 200% in ${rtl ? 'Arabic' : 'English'}',
      (tester) async {
        useScreen(tester, const Size(320, 640));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        final chat = FakeChatRepository(
          messages: [
            chatMessageFrom('q', 'p1', 'Karim', 'Question?', asked: 'p0'),
            chatMessageFrom('last', 'p2', 'Ali', 'A short hint'),
          ],
        );
        addTearDown(chat.incoming.close);
        await tester.pumpWidget(
          _app(chat, language: rtl ? 'ar' : 'en', scale: 2),
        );
        await _pump(tester);

        expect(tester.takeException(), isNull);
        expect(_row, findsNothing);
        for (final finder in [_send, _close, find.byType(TextField)]) {
          expect(tester.getRect(finder).bottom, lessThanOrEqualTo(340));
          expect(finder.hitTestable(), findsOneWidget);
        }
        final viewport = tester.getRect(find.byKey(const Key('chat-messages')));
        final hint = tester.getRect(find.text('Question?').first);
        expect(viewport.height, greaterThan(hint.height));
        expect(hint.top, greaterThanOrEqualTo(viewport.top));
        expect(hint.bottom, lessThanOrEqualTo(viewport.bottom));
        await tester.enterText(find.byType(TextField), 'Reply');
        await tester.tap(_send);
        await _pump(tester);
        expect(chat.targets.single, (asked: null, reply: 'q'));
      },
    );
  }
}
