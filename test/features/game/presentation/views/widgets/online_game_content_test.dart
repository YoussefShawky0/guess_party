import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/chat/presentation/widgets/talk_word_card.dart';
import 'package:guess_party/features/game/presentation/views/widgets/character_card.dart';
import 'package:guess_party/features/game/presentation/views/widgets/online_game_content.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../../helpers/game_ui_helpers.dart';
import '../../../../../helpers/online_round_helpers.dart';

class _Calls {
  int skipHints = 0;
  int skipVoting = 0;
  int nextRound = 0;
  int gameEnd = 0;
  final votes = <String>[];
}

Widget _content(
  GameLoaded state,
  _Calls calls, {
  FakeGameCubit? cubit,
  FakeChatRepository? chat,
  bool unresolved = false,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Brightness brightness = Brightness.dark,
}) {
  final me = state.gameState.players
      .where((p) => p.id == state.gameState.currentPlayerId)
      .first;
  return onlineRoundApp(
    cubit: cubit ?? FakeGameCubit(state),
    chat: chat,
    locale: locale,
    textScale: textScale,
    brightness: brightness,
    child: OnlineGameContent(
      state: state,
      currentPlayer: unresolved ? null : me,
      isFinalizingVoting: false,
      onPhaseTimeUp: () {},
      onSkipHints: () => calls.skipHints++,
      onSkipVoting: () => calls.skipVoting++,
      onShowResults: () {},
      onNextRound: () => calls.nextRound++,
      onGameEnd: () => calls.gameEnd++,
      onVote: calls.votes.add,
      onLeave: () {},
    ),
  );
}

Future<void> _load(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));
}

Map<String, String?> _allVotes(int n) => {
  for (var i = 0; i < n; i++) 'p$i': i == 1 ? 'p2' : 'p1',
};

void main() {
  setUpAll(loadGameFonts);

  testWidgets('hints: one clock, the card, and the chat input as hint input', (
    tester,
  ) async {
    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound()), _Calls()),
    );
    await _load(tester);
    expect(find.byType(RoundCountdown), findsOneWidget);
    expect(find.byType(TalkWordCard), findsOneWidget);
    expect(find.text('Round 1 of 3'), findsOneWidget);
    expect(find.text('Write your hint'), findsOneWidget);
    // One input only: no second way to submit a hint.
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    expect(find.byKey(const Key('round-leave')), findsOneWidget);
  });

  for (final phase in [GamePhase.hints, GamePhase.voting]) {
    testWidgets('online ${phase.name} covers the word on inactive', (
      tester,
    ) async {
      await tester.pumpWidget(
        _content(onlineLoaded(round: onlineRound(phase: phase)), _Calls()),
      );
      await _load(tester);
      expect(find.text('Cat'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await tester.pump();
      expect(find.text('Cat'), findsNothing);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('Cat'), findsNothing);
      await tester.tap(
        find.byType(phase == GamePhase.hints ? TalkWordCard : CharacterCard),
      );
      await tester.pump();
      expect(find.text('Cat'), findsOneWidget);
    });
  }

  testWidgets('only the host can vote now, after confirming', (tester) async {
    final calls = _Calls();
    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound()), calls),
    );
    await _load(tester);
    await tester.tap(find.byTooltip('Vote now'));
    await settle(tester);
    expect(find.text('Skip hints?'), findsOneWidget);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(calls.skipHints, 1);

    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound(), me: 'p2'), _Calls()),
    );
    await _load(tester);
    expect(find.byTooltip('Vote now'), findsNothing);
  });

  testWidgets('imposter and innocent see their own card; no identity syncs', (
    tester,
  ) async {
    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound()), _Calls()),
    );
    await _load(tester);
    expect(find.text('Cat'), findsOneWidget);

    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound(), me: 'p1'), _Calls()),
    );
    await _load(tester);
    expect(find.text('You are the Imposter'), findsOneWidget);

    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound()), _Calls(), unresolved: true),
    );
    await _load(tester);
    expect(find.byType(OnlineRoleSyncCard), findsOneWidget);
    expect(find.text('Syncing your role...'), findsOneWidget);
    expect(find.byType(TalkWordCard), findsNothing);
    expect(find.text('You are the Imposter'), findsNothing);
    expect(find.text('Cat'), findsNothing);

    // An innocent who has no word yet must not be shown a guess.
    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound(character: null)), _Calls()),
    );
    await _load(tester);
    expect(find.byType(OnlineRoleSyncCard), findsOneWidget);
  });

  testWidgets(
    'the card stays hidden across updates and returns on a new round',
    (tester) async {
      await tester.pumpWidget(
        _content(onlineLoaded(round: onlineRound()), _Calls()),
      );
      await _load(tester);
      await tester.tap(find.byType(TalkWordCard));
      await tester.pump();
      expect(find.text('Hidden'), findsOneWidget);

      // A game-state update in the same round.
      await tester.pumpWidget(
        _content(
          onlineLoaded(round: onlineRound(), nonFatalMessageId: 4),
          _Calls(),
        ),
      );
      await _load(tester);
      expect(find.text('Hidden'), findsOneWidget);

      // Hints become voting in the same round: still hidden.
      await tester.pumpWidget(
        _content(
          onlineLoaded(round: onlineRound(phase: GamePhase.voting)),
          _Calls(),
        ),
      );
      await _load(tester);
      expect(find.text('Hidden'), findsOneWidget);

      // A new round shows the card again.
      await tester.pumpWidget(
        _content(
          onlineLoaded(round: onlineRound(id: 'round-2', roundNumber: 2)),
          _Calls(),
        ),
      );
      await _load(tester);
      expect(find.text('Hidden'), findsNothing);
      expect(find.text('Cat'), findsOneWidget);
    },
  );

  testWidgets('the chat keeps its cubit and typed text through updates', (
    tester,
  ) async {
    // Rule 7.
    final chat = FakeChatRepository();
    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound()), _Calls(), chat: chat),
    );
    await _load(tester);
    await tester.enterText(find.byType(TextField), 'my hint');
    expect(chat.loads, 1);

    await tester.tap(find.byType(TalkWordCard));
    await tester.pump();
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    addTearDown(tester.view.resetViewInsets);
    await tester.pumpWidget(
      _content(
        onlineLoaded(round: onlineRound(), nonFatalMessageId: 1),
        _Calls(),
        chat: chat,
      ),
    );
    await _load(tester);
    tester.view.resetViewInsets();
    await tester.pump();

    expect(chat.loads, 1);
    expect(find.text('my hint'), findsOneWidget);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    for (final unresolved in [false, true]) {
      testWidgets('keyboard open on a small phone, ${locale.languageCode}'
          '${unresolved ? ', role syncing' : ''}: card, last message and '
          'input stay usable', (tester) async {
        useScreen(tester, const Size(320, 640));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        addTearDown(tester.view.resetViewInsets);
        final chat = FakeChatRepository(
          messages: [
            for (var i = 0; i < 8; i++)
              chatMessageFrom(
                'm$i',
                'p${i % 3 + 1}',
                'Player ${i % 3 + 1}',
                'message $i',
              ),
          ],
        );
        await tester.pumpWidget(
          _content(
            onlineLoaded(round: onlineRound()),
            _Calls(),
            chat: chat,
            locale: locale,
            textScale: 2,
            unresolved: unresolved,
          ),
        );
        await _load(tester);
        expect(tester.takeException(), isNull);

        expect(find.byKey(const Key('chat-player-row')), findsNothing);
        const visibleBottom = 640.0 - 300;
        final list = tester.getRect(find.byType(ListView));
        final newest = tester.getRect(find.text('message 7'));
        // Really on screen: inside the list's own visible area.
        expect(list.height, greaterThan(newest.height));
        expect(newest.top, greaterThanOrEqualTo(list.top));
        expect(newest.bottom, lessThanOrEqualTo(list.bottom));
        for (final finder in [
          find.byType(unresolved ? OnlineRoleSyncCard : TalkWordCard),
          find.byType(TextField),
        ]) {
          final rect = tester.getRect(finder);
          expect(rect.top, greaterThanOrEqualTo(0), reason: '$finder');
          expect(rect.bottom, lessThanOrEqualTo(visibleBottom));
        }
        // The input is reachable.
        await tester.enterText(find.byType(TextField), 'typing');
        expect(find.text('typing'), findsOneWidget);
      });
    }
  }

  testWidgets('chat bubbles show the sender avatar, or a letter if they left', (
    tester,
  ) async {
    final chat = FakeChatRepository(
      messages: [
        chatMessageFrom('in-room', 'p2', 'Player 2', 'hello'),
        chatMessageFrom('gone', 'left-player', 'Zed', 'bye'),
      ],
    );
    await tester.pumpWidget(
      _content(onlineLoaded(round: onlineRound()), _Calls(), chat: chat),
    );
    await _load(tester);
    final inRoom = tester.widget<PlayerAvatar>(
      find.byKey(const Key('chat-avatar-in-room')),
    );
    final gone = tester.widget<PlayerAvatar>(
      find.byKey(const Key('chat-avatar-gone')),
    );
    expect(inRoom.avatarId, isNotNull);
    expect(gone.avatarId, isNull);
    expect(gone.name, 'Zed');
  });

  testWidgets('voting: picking a face and confirming goes through onVote', (
    tester,
  ) async {
    final calls = _Calls();
    await tester.pumpWidget(
      _content(
        onlineLoaded(round: onlineRound(phase: GamePhase.voting)),
        calls,
      ),
    );
    await _load(tester);
    expect(find.byType(RoundCountdown), findsOneWidget);
    await tester.tap(find.byKey(const Key('suspect-p2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    await tester.pump();
    expect(calls.votes, ['p2']);
  });

  testWidgets('results: the host moves on, a guest waits; last round is gold', (
    tester,
  ) async {
    final calls = _Calls();
    final results = onlineRound(phase: GamePhase.results, votes: _allVotes(4));
    await tester.pumpWidget(_content(onlineLoaded(round: results), calls));
    await _load(tester);
    expect(find.byType(RoundCountdown), findsNothing);
    await tester.tap(find.byKey(const Key('results-next-round')));
    expect(calls.nextRound, 1);

    await tester.pumpWidget(
      _content(onlineLoaded(round: results, me: 'p2'), calls),
    );
    await _load(tester);
    expect(find.byKey(const Key('results-next-round')), findsNothing);
    expect(
      find.text('Waiting for the host to start the next round...'),
      findsOneWidget,
    );

    final last = onlineRound(
      phase: GamePhase.results,
      roundNumber: 3,
      votes: _allVotes(4),
    );
    await tester.pumpWidget(_content(onlineLoaded(round: last), calls));
    await _load(tester);
    await tester.tap(find.byKey(const Key('results-view-leaderboard')));
    expect(calls.gameEnd, 1);

    await tester.pumpWidget(
      _content(onlineLoaded(round: last, me: 'p2'), calls),
    );
    await _load(tester);
    expect(
      find.text('Waiting for the host to show the leaderboard...'),
      findsOneWidget,
    );
  });

  for (final (size, scale) in layoutScreens) {
    for (final locale in const [Locale('en'), Locale('ar')]) {
      for (final brightness in Brightness.values) {
        for (final count in [4, 10]) {
          testWidgets(
            'layout: $count players, ${size.width.toInt()}x${size.height.toInt()} '
            'at $scale, ${locale.languageCode}, ${brightness.name}',
            (tester) async {
              useScreen(tester, size);
              final chat = FakeChatRepository(
                messages: [
                  chatMessageFrom(
                    'm1',
                    'p2',
                    'Player 2',
                    'A long hint that goes on and on and on for a while',
                  ),
                  chatMessageFrom('m2', 'p0', 'Player 0', 'short'),
                ],
              );
              for (final round in [
                onlineRound(required: count),
                onlineRound(
                  phase: GamePhase.voting,
                  required: count,
                  votes: {for (var i = 3; i < count; i++) 'p$i': 'p1'},
                ),
                onlineRound(
                  phase: GamePhase.voting,
                  required: count,
                  votes: {'p0': 'p1'},
                ),
                onlineRound(
                  phase: GamePhase.results,
                  required: count,
                  votes: _allVotes(count),
                ),
              ]) {
                await tester.pumpWidget(
                  _content(
                    onlineLoaded(round: round, playerCount: count),
                    _Calls(),
                    chat: chat,
                    locale: locale,
                    textScale: scale,
                    brightness: brightness,
                  ),
                );
                await _load(tester);
                expect(
                  tester.takeException(),
                  isNull,
                  reason: round.phase.name,
                );
              }
            },
          );
        }
      }
    }
  }
}
