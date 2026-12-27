import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/round_result_view.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/online_game_content.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/views/widgets/profile/profile_stage.dart';
import 'package:guess_party/features/room/domain/entities/room.dart';
import 'package:guess_party/features/room/presentation/views/widgets/players_list.dart';
import 'package:guess_party/features/season/presentation/own_name_color_builder.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/widgets/chat_message_bubble.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/online_round_helpers.dart';
import '../../helpers/season_fakes.dart';

/// [players] where the ids in [gold] carry the gold name.
List<Player> _withGold(List<Player> players, Set<String> gold) => [
  for (final p in players)
    Player(
      id: p.id,
      roomId: p.roomId,
      userId: p.userId,
      username: p.username,
      score: p.score,
      isHost: p.isHost,
      nameColor: gold.contains(p.id) ? NameColor.gold : NameColor.none,
    ),
];

/// The names of [players] drawn in either gold. Other things on a screen may
/// be gold too; those are not names.
Finder _goldNames(List<Player> players) => find.byWidgetPredicate(
  (widget) =>
      widget is Text &&
      players.any((player) => player.username == widget.data) &&
      (widget.style?.color == AppColors.rewardGold ||
          widget.style?.color == NameColor.goldOnLight),
);
Color? _colorOf(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

Future<void> _phone(WidgetTester tester, [Size? size]) async {
  tester.view.physicalSize = size ?? const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Widget _page(Widget child, {bool light = false}) => MaterialApp(
  theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

const _room = Room(
  id: 'r',
  hostId: 'u0',
  category: '',
  maxRounds: 3,
  currentRound: 0,
  roomCode: 'ABCD',
  status: 'waiting',
  usedCharacterIds: [],
  maxPlayers: 8,
  roundDuration: 60,
  gameMode: 'online',
);

void main() {
  setUpAll(loadGameFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final light in [false, true]) {
    final gold = light ? NameColor.goldOnLight : AppColors.rewardGold;
    final theme = light ? 'light' : 'dark';

    testWidgets('waiting room list ($theme)', (tester) async {
      await _phone(tester);
      final players = _withGold(onlinePlayers(3), {'p1'});
      await tester.pumpWidget(
        gameTestApp(
          home: Theme(
            data: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            child: Scaffold(
              body: PlayersList(room: _room, players: players),
            ),
          ),
        ),
      );
      expect(_goldNames(players), findsOneWidget);
      expect(_colorOf(tester, 'Player 1'), gold);
      expect(_colorOf(tester, 'Player 0'), isNot(gold));
    });

    // The chat only exists on the hint screen, where a colour could look like
    // a clue about the role: its names keep the normal colour.
    testWidgets('chat names keep the normal colour ($theme)', (tester) async {
      await _phone(tester);
      final players = _withGold(onlinePlayers(2), {'p1', 'p0'});
      ChatMessage message(String id, Player from) => ChatMessage(
        id: id,
        roomId: 'r',
        roundId: 'x',
        playerId: from.id,
        username: from.username,
        content: 'hello $id',
        createdAt: DateTime(2027),
      );
      await tester.pumpWidget(
        gameTestApp(
          home: Theme(
            data: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            child: Scaffold(
              body: ChatMessageBubble(
                message: message('1', players[1]),
                sender: players[1],
                isCurrentUser: false,
                onLongPress: () {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Player 1'), findsOneWidget);
      expect(_goldNames(players), findsNothing);
    });
    testWidgets('the vote result ($theme)', (tester) async {
      await _phone(tester, const Size(390, 1400));
      final players = _withGold(onlinePlayers(4), {'p3'});
      await tester.pumpWidget(
        onlineRoundApp(
          brightness: light ? Brightness.light : Brightness.dark,
          child: RoundResultView(
            round: onlineRound(
              phase: GamePhase.results,
              votes: const {'p0': 'p1', 'p2': 'p1', 'p3': 'p1', 'p1': 'p2'},
            ),
            players: players,
            playerScores: const {'p0': 10, 'p1': 25, 'p2': 15, 'p3': 0},
            totalRounds: 3,
            onLeave: () {},
            action: null,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(_goldNames(players), findsOneWidget);
      expect(_colorOf(tester, 'Player 3'), gold);
    });

    testWidgets('the final leaderboard: podium and list ($theme)', (
      tester,
    ) async {
      await _phone(tester, const Size(390, 1400));
      final players = _withGold(onlinePlayers(4), {'p0', 'p3'});
      await tester.pumpWidget(
        gameTestApp(
          disableAnimations: true,
          home: Theme(
            data: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            child: GameOverView(
              players: players,
              playerScores: const {'p0': 40, 'p1': 30, 'p2': 20, 'p3': 10},
            ),
          ),
        ),
      );
      // The winner on the podium and the fourth in the list.
      expect(_goldNames(players), findsNWidgets(2));
      expect(_colorOf(tester, 'Player 0'), gold);
      expect(_colorOf(tester, 'Player 3'), gold);
    });
  }

  testWidgets('Shared-Device Mode leaderboard has no gold names', (
    tester,
  ) async {
    await _phone(tester, const Size(390, 1400));
    final players = _withGold(onlinePlayers(4), {'p0', 'p3'});
    await tester.pumpWidget(
      gameTestApp(
        disableAnimations: true,
        home: GameOverView(
          players: players,
          playerScores: const {'p0': 40, 'p1': 30, 'p2': 20, 'p3': 10},
          gameMode: GameConstants.gameModeLocal,
        ),
      ),
    );
    expect(find.text('Player 0'), findsOneWidget);
    expect(_goldNames(players), findsNothing);
  });

  group('screens where a colour could look like a clue', () {
    // Everybody carries the gold name, the long name of p2 included.
    final players = _withGold(onlinePlayers(4), {'p0', 'p1', 'p2', 'p3'});

    Future<void> show(WidgetTester tester, GamePhase phase) async {
      await _phone(tester, const Size(390, 1400));
      final state = onlineLoaded(
        round: onlineRound(phase: phase),
        players: players,
      );
      final chat = FakeChatRepository(
        messages: [
          for (final (i, p) in players.indexed.skip(1))
            chatMessageFrom('m$i', p.id, p.username, 'hello $i'),
        ],
      );
      addTearDown(chat.incoming.close);
      await tester.pumpWidget(
        onlineRoundApp(
          cubit: FakeGameCubit(state),
          chat: chat,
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
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
    }

    testWidgets('the hint screen and its chat draw every name the same', (
      tester,
    ) async {
      await show(tester, GamePhase.hints);
      expect(find.text('hello 1'), findsOneWidget);
      expect(find.text('Player 1'), findsWidgets);
      expect(_goldNames(players), findsNothing);
    });

    testWidgets('the voting screen draws every name the same', (tester) async {
      await show(tester, GamePhase.voting);
      expect(find.text('Player 1'), findsWidgets);
      expect(_goldNames(players), findsNothing);
    });
  });
  group('the Profile', () {
    const user = UserInfo(
      id: 'player',
      username: 'Sam',
      isAnonymous: false,
      email: 'sam@example.com',
      isLegacyAccount: false,
    );

    testWidgets('shows the owner name in gold on the blue stage', (
      tester,
    ) async {
      await _phone(tester);
      await tester.pumpWidget(
        _page(
          ProfileStage(
            userInfo: user,
            onEditAvatar: () {},
            nameColor: NameColor.gold,
          ),
        ),
      );
      expect(_colorOf(tester, 'Sam'), AppColors.rewardGold);
    });

    testWidgets('reads the colour of the signed-in account from the season', (
      tester,
    ) async {
      await _phone(tester);
      final season = await loadedSeason(
        FakeSeasonRepository.answering(
          seasonSnapshot(extras: const ['gold'], nameColor: 'gold'),
        ),
      );
      addTearDown(season.close);
      NameColor? seen;
      await tester.pumpWidget(
        BlocProvider.value(
          value: season,
          child: _page(
            OwnNameColorBuilder(
              builder: (context, color) {
                seen = color;
                return const SizedBox.shrink();
              },
            ),
          ),
        ),
      );
      expect(seen, NameColor.gold);
    });

    testWidgets('is the normal colour without seasons', (tester) async {
      await _phone(tester);
      NameColor? seen;
      await tester.pumpWidget(
        _page(
          OwnNameColorBuilder(
            builder: (context, color) {
              seen = color;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      expect(seen, NameColor.none);
    });

    testWidgets('a long gold name wraps at 320 wide and scale 1.6', (
      tester,
    ) async {
      await _phone(tester, const Size(320, 640));
      await tester.pumpWidget(
        gameTestApp(
          textScale: 1.6,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileStage(
                userInfo: const UserInfo(
                  id: 'player',
                  username: 'اسم طويل جدا جدا جدا لصاحب الحساب الدهبي',
                  isAnonymous: false,
                  email: 'sam@example.com',
                  isLegacyAccount: false,
                ),
                onEditAvatar: () {},
                nameColor: NameColor.gold,
              ),
            ),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
