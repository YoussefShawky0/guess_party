import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/chat/domain/entities/chat_cursor.dart';
import 'package:guess_party/features/chat/domain/entities/chat_message.dart';
import 'package:guess_party/features/chat/domain/entities/chat_page.dart';
import 'package:guess_party/features/chat/domain/repositories/chat_repository.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import 'game_test_fixtures.dart';

const onlineTestCharacter = Character(
  id: 'c1',
  name: 'قطة',
  nameEn: 'Cat',
  emoji: 'x',
  category: 'animals',
  difficulty: 'easy',
  isActive: true,
);

/// [count] players: `p0` is the host, `p1` is the imposter.
List<Player> onlinePlayers(
  int count, {
  String longName = 'A very long player name that cannot fit',
}) => [
  for (var i = 0; i < count; i++)
    Player(
      id: 'p$i',
      roomId: 'room-1',
      userId: 'u$i',
      username: i == 2 ? longName : 'Player $i',
      score: 0,
      isHost: i == 0,
    ),
];

RoundInfo onlineRound({
  String id = 'round-1',
  int roundNumber = 1,
  GamePhase phase = GamePhase.hints,
  Character? character = onlineTestCharacter,
  String? imposterId = 'p1',
  Map<String, String?> votes = const {},
  int required = 4,
  int? submitted,
}) => RoundInfo(
  id: id,
  roomId: 'room-1',
  imposterPlayerId: imposterId,
  character: character,
  roundNumber: roundNumber,
  phase: phase,
  phaseEndTime: phase2Clock.after(const Duration(minutes: 5)),
  imposterRevealed: false,
  playerIds: List.generate(required, (i) => 'p$i'),
  playerHints: const {},
  playerVotes: votes,
  requiredVoteCount: required,
  submittedVoteCount: submitted ?? votes.length,
);

/// Online game as seen by [me] (a player id such as `p0`).
GameLoaded onlineLoaded({
  required RoundInfo round,
  int playerCount = 4,
  String me = 'p0',
  int totalRounds = 3,
  Map<String, int>? scores,
  int nonFatalMessageId = 0,
  List<Player>? players,
}) => GameLoaded(
  GameStateEntity(
    roomId: 'room-1',
    currentRound: round,
    players: players ?? onlinePlayers(playerCount),
    currentPlayerId: me,
    totalRounds: totalRounds,
    roundDuration: 60,
    playerScores:
        scores ?? {for (var i = 0; i < playerCount; i++) 'p$i': i * 5},
    gameMode: 'online',
  ),
  nonFatalMessageId: nonFatalMessageId,
);

class _NoRepository implements GameRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _NoClock implements ServerClock {
  @override
  Future<DateTime> getServerTime() async => phase2Clock.now;
}

/// A [GameCubit] the test drives by hand: [push] emits a state, and the
/// commands the screens call are recorded instead of reaching a server.
class FakeGameCubit extends GameCubit {
  FakeGameCubit(GameState initial)
    : super(
        gameRepository: _NoRepository(),
        timeSyncService: TimeSyncService(_NoClock()),
      ) {
    emit(initial);
  }

  final progressCalls = <String>[];
  final finalizeCalls = <String>[];
  final votes = <String>[];

  /// Completes the pending `progressPhase` call.
  Completer<void> progressGate = Completer<void>();

  @override
  DateTime get serverNow => phase2Clock.now;

  void push(GameState next) => emit(next);

  @override
  Future<bool> progressPhase(String roundId) async {
    progressCalls.add(roundId);
    await progressGate.future;
    return true;
  }

  @override
  Future<bool> finalizeVoting(String roundId, String reason) async {
    finalizeCalls.add('$roundId:$reason');
    return true;
  }

  @override
  Future<bool> sendVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async {
    votes.add('$roundId:$voterId:$votedPlayerId');
    return true;
  }
}

/// Chat repository that serves [messages] once and records its calls.
class FakeChatRepository implements ChatRepository {
  FakeChatRepository({this.messages = const []});

  final List<ChatMessage> messages;
  int loads = 0;
  final sent = <String>[];
  final targets = <({String? asked, String? reply})>[];
  Object? sendError;
  bool muteFails = false;
  final muteCalls = <String>[];
  final incoming = StreamController<ChatMessage>.broadcast();

  @override
  Future<ChatPage> getMessages({
    required String roomId,
    required String roundId,
    ChatCursor? before,
    int limit = 30,
  }) async {
    loads++;
    return ChatPage(messages: messages, nextCursor: null);
  }

  @override
  Future<ChatMessage> sendMessage({
    required String roomId,
    required String roundId,
    required String content,
    String? askedPlayerId,
    String? replyToId,
  }) async {
    sent.add(content);
    targets.add((asked: askedPlayerId, reply: replyToId));
    if (sendError case final error?) throw error;
    return chatMessageFrom(
      'sent-${sent.length}',
      'p0',
      'Player 0',
      content,
      asked: askedPlayerId,
      reply: replyToId,
    );
  }

  @override
  Future<void> setMuted({
    required String roomId,
    required String playerId,
    required bool muted,
  }) async {
    muteCalls.add('$playerId:$muted');
    if (muteFails) throw Exception('mute failed');
  }

  @override
  Stream<ChatMessage> watchNewMessages({
    required String roomId,
    required String roundId,
    void Function()? onSubscribed,
  }) {
    onSubscribed?.call();
    return incoming.stream;
  }
}

ChatMessage chatMessageFrom(
  String id,
  String playerId,
  String username,
  String content, {
  String? asked,
  String? reply,
  DateTime? createdAt,
}) => ChatMessage(
  id: id,
  roomId: 'room-1',
  roundId: 'round-1',
  playerId: playerId,
  username: username,
  content: content,
  createdAt: createdAt ?? DateTime.utc(2030, 1, 1),
  askedPlayerId: asked,
  replyToId: reply,
);

/// The real theme, l10n and providers a round screen needs, in a [Scaffold]
/// like the game screen's.
Widget onlineRoundApp({
  required Widget child,
  FakeGameCubit? cubit,
  FakeChatRepository? chat,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Brightness brightness = Brightness.dark,
}) {
  final theme = brightness == Brightness.dark
      ? AppTheme.darkTheme
      : AppTheme.lightTheme;
  Widget body = Scaffold(
    backgroundColor: theme.scaffoldBackgroundColor,
    body: child,
  );
  if (cubit != null) {
    body = BlocProvider<GameCubit>.value(value: cubit, child: body);
  }
  return RepositoryProvider<GameFeedback>.value(
    value: SilentGameFeedback(),
    child: RepositoryProvider<ChatRepository>.value(
      value: chat ?? FakeChatRepository(),
      child: MaterialApp(
        theme: theme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: body,
      ),
    ),
  );
}

/// Sets the test screen to [size] logical pixels.
void useScreen(WidgetTester tester, Size size) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = size;
  addTearDown(tester.view.reset);
}

/// The screens the layout rule asks for.
const layoutScreens = <(Size, double)>[
  (Size(320, 640), 1.3),
  (Size(360, 800), 1),
];

/// Lets animations and dialogs finish. `pumpAndSettle` would wait forever on
/// the indeterminate spinners these screens show.
Future<void> settle(WidgetTester tester) =>
    tester.pump(const Duration(milliseconds: 500));
