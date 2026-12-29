import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/utils/typedef.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/game/presentation/views/game_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_lifecycle_manager.dart';
import 'package:guess_party/features/chat/presentation/widgets/talk_word_card.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';

import '../../../../helpers/game_test_fixtures.dart';
import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

class _NoRooms implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

class _Session extends Fake implements AuthSessionService {
  @override
  String get currentUserId => 'u0';
}

class _PresenceCubit extends FakeGameCubit {
  _PresenceCubit(super.initial);

  final presenceCalls = <bool>[];
  Future<bool>? presenceGate;

  @override
  Future<bool> setCurrentPlayerPresence({
    required String roomId,
    required String userId,
    required bool isOnline,
  }) async {
    presenceCalls.add(isOnline);
    return await presenceGate ?? true;
  }

  @override
  Future<void> refreshGameStateOnResume({
    required String roomId,
    int maxRetries = 3,
  }) async {}
}

class _EndingCubit extends FakeGameCubit {
  _EndingCubit(super.initial, this._me);

  final String _me;
  final finished = <String>[];
  final gate = Completer<void>();

  @override
  String get currentPlayerId => _me;

  @override
  Future<bool> finishGame(String roomId) async {
    finished.add(roomId);
    await gate.future;
    return true;
  }
}

/// Refuses every advance and, like the real cubit, announces why.
class _RefusingCubit extends FakeGameCubit {
  _RefusingCubit(super.initial);

  bool refuse = true;
  AppErrorCode code = AppErrorCode.notEnoughPlayersToAdvance;
  int _messageId = 0;

  @override
  Future<bool> progressPhase(String roundId) async {
    progressCalls.add(roundId);
    if (!refuse) return true;
    final current = state as GameLoaded;
    push(
      GameLoaded(
        current.gameState,
        nonFatalError: code,
        nonFatalMessageId: ++_messageId,
      ),
    );
    return false;
  }
}

class _PresenceRooms extends _NoRooms {
  final staleThresholds = <int>[];
  final leaveGate = Completer<void>();
  var leaves = 0;

  @override
  ResultFuture<void> leaveRoom({
    required String playerId,
    required String roomId,
    required bool isHost,
  }) async {
    leaves++;
    await leaveGate.future;
    return const Right(null);
  }

  @override
  ResultFuture<void> markStalePlayersOffline({
    required String roomId,
    required int staleSeconds,
  }) async {
    staleThresholds.add(staleSeconds);
    return const Right(null);
  }
}

Widget _presenceScreen(_PresenceCubit cubit, _PresenceRooms rooms) =>
    onlineRoundApp(
      cubit: cubit,
      child: GameLifecycleManager(
        roomId: 'room-1',
        session: _Session(),
        roomRepository: rooms,
        child: const SizedBox.shrink(),
      ),
    );

Widget _screen(FakeGameCubit cubit) => onlineRoundApp(
  cubit: cubit,
  child: GameViewContent(roomId: 'room-1', roomRepository: _NoRooms()),
);

VoidCallback _timeUp(WidgetTester tester) =>
    tester.widget<RoundCountdown>(find.byType(RoundCountdown)).onTimeUp;

void main() {
  setUpAll(loadGameFonts);

  testWidgets('waiting for a future round shows a message and a way to leave', (
    tester,
  ) async {
    final cubit = FakeGameCubit(
      GameWaitingForRound(players: onlinePlayers(4), roundNumber: 2),
    );
    await tester.pumpWidget(_screen(cubit));
    expect(find.text('You’ll join in the next round.'), findsOneWidget);
    expect(find.byKey(const Key('round-leave')), findsOneWidget);
    expect(find.byType(RoundCountdown), findsNothing);
    expect(find.byType(TalkWordCard), findsNothing);
  });

  group('waiting for the next round', () {
    for (final (me, isHost) in [('p0', true), ('p2', false)]) {
      testWidgets('the end-game button is ${isHost ? '' : 'not '}shown', (
        tester,
      ) async {
        final cubit = _EndingCubit(
          GameWaitingForRound(players: onlinePlayers(4), roundNumber: 2),
          me,
        );
        await tester.pumpWidget(_screen(cubit));
        expect(
          find.byKey(const Key('waiting-end-game')),
          isHost ? findsOneWidget : findsNothing,
        );
      });
    }

    testWidgets('the host ends the game once while it runs', (tester) async {
      final cubit = _EndingCubit(
        GameWaitingForRound(players: onlinePlayers(4), roundNumber: 2),
        'p0',
      );
      await tester.pumpWidget(_screen(cubit));

      await tester.tap(find.byKey(const Key('waiting-end-game')));
      await tester.pump();
      await tester.tap(find.byKey(const Key('waiting-end-game')));
      await tester.pump();
      expect(cubit.finished, ['room-1']);

      cubit.gate.complete();
      await tester.pump();
    });
  });

  testWidgets(
    'the host can retry or finish after the server refuses the next round',
    (tester) async {
      final loaded = onlineLoaded(round: onlineRound(phase: GamePhase.results));
      final cubit = FakeGameCubit(loaded);
      await tester.pumpWidget(_screen(cubit));
      cubit.push(
        GameLoaded(
          loaded.gameState,
          nonFatalError: AppErrorCode.notEnoughPlayers,
          nonFatalMessageId: 1,
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('results-next-round')), findsOneWidget);
      expect(find.byKey(const Key('results-finish-game')), findsOneWidget);
      cubit.push(loaded);
      await tester.pump();
      expect(find.byKey(const Key('results-finish-game')), findsOneWidget);
    },
  );

  testWidgets('leaving waits for the current heartbeat before writing', (
    tester,
  ) async {
    final heartbeat = Completer<bool>();
    final cubit = _PresenceCubit(
      onlineLoaded(round: onlineRound(phase: GamePhase.results)),
    )..presenceGate = heartbeat.future;
    final rooms = _PresenceRooms();
    await tester.pumpWidget(
      onlineRoundApp(
        cubit: cubit,
        child: GameLifecycleManager(
          roomId: 'room-1',
          session: _Session(),
          roomRepository: rooms,
          child: GameViewContent(roomId: 'room-1', roomRepository: rooms),
        ),
      ),
    );
    expect(cubit.presenceCalls, [true]);
    await tester.tap(find.byKey(const Key('round-leave')));
    await tester.pump();
    expect(rooms.leaves, 0);
    heartbeat.complete(true);
    await tester.pump();
    expect(rooms.leaves, 1);
    await tester.pumpWidget(const SizedBox.shrink());
    rooms.leaveGate.complete();
    await tester.pump();
  });

  testWidgets('the screen has no app bar; the stage has the leave button', (
    tester,
  ) async {
    final cubit = FakeGameCubit(onlineLoaded(round: onlineRound()));
    await tester.pumpWidget(_screen(cubit));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(AppBar), findsNothing);

    // Leaving during hints still asks first (rule 9).
    await tester.tap(find.byKey(const Key('round-leave')));
    await settle(tester);
    expect(find.byType(AlertDialog), findsOneWidget);
  });

  testWidgets('loading, errors and an empty room keep the leave button', (
    tester,
  ) async {
    final cubit = FakeGameCubit(GameLoading());
    await tester.pumpWidget(_screen(cubit));
    final leave = find.byKey(const Key('round-leave'));
    expect(leave, findsOneWidget);
    cubit.push(const GameError(AppErrorCode.roundNotFound));
    await tester.pump();
    expect(leave, findsOneWidget);
    final empty = onlineLoaded(round: onlineRound());
    cubit.push(GameLoaded(empty.gameState.copyWith(players: [])));
    await tester.pump();
    expect(leave, findsOneWidget);
  });

  group('the word stays covered after an app switch during loading', () {
    void resumeAfterTest(WidgetTester tester) => addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );

    testWidgets('switched away and back before the game loaded', (
      tester,
    ) async {
      resumeAfterTest(tester);
      final cubit = FakeGameCubit(GameLoading());
      await tester.pumpWidget(_screen(cubit));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      cubit.push(onlineLoaded(round: onlineRound()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Cat'), findsNothing);

      await tester.tap(find.byType(TalkWordCard));
      await tester.pump();
      expect(find.text('Cat'), findsOneWidget);
    });

    testWidgets('loaded while the app was still inactive', (tester) async {
      resumeAfterTest(tester);
      final cubit = FakeGameCubit(GameLoading());
      await tester.pumpWidget(_screen(cubit));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      cubit.push(onlineLoaded(round: onlineRound()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Cat'), findsNothing);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('Cat'), findsNothing);
    });

    testWidgets('a normal start shows the word without a tap', (tester) async {
      final cubit = FakeGameCubit(GameLoading());
      await tester.pumpWidget(_screen(cubit));
      cubit.push(onlineLoaded(round: onlineRound()));
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Cat'), findsOneWidget);
    });
  });

  group('online game presence', () {
    void changeLifecycle(WidgetTester tester, AppLifecycleState state) =>
        tester.binding.handleAppLifecycleStateChanged(state);

    setUp(() {
      final binding = TestWidgetsFlutterBinding.instance;
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(() {
        binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      });
    });

    testWidgets('inactive keeps ticking and background stops presence', (
      tester,
    ) async {
      final cubit = _PresenceCubit(onlineLoaded(round: onlineRound()));
      final rooms = _PresenceRooms();
      await tester.pumpWidget(_presenceScreen(cubit, rooms));
      expect(cubit.presenceCalls, [true]);
      expect(rooms.staleThresholds, isEmpty);

      changeLifecycle(tester, AppLifecycleState.inactive);
      await tester.pump();
      expect(cubit.presenceCalls, [true]);
      await tester.pump(const Duration(seconds: 25));
      expect(cubit.presenceCalls, [true, true]);
      expect(rooms.staleThresholds, [90]);

      changeLifecycle(tester, AppLifecycleState.hidden);
      changeLifecycle(tester, AppLifecycleState.paused);
      changeLifecycle(tester, AppLifecycleState.detached);
      await tester.pump(const Duration(seconds: 50));
      expect(cubit.presenceCalls, [true, true]);
      expect(rooms.staleThresholds, [90]);
    });

    testWidgets('game loaded in the background starts presence on resume', (
      tester,
    ) async {
      final cubit = _PresenceCubit(GameLoading());
      final rooms = _PresenceRooms();
      await tester.pumpWidget(_presenceScreen(cubit, rooms));
      changeLifecycle(tester, AppLifecycleState.hidden);
      cubit.push(onlineLoaded(round: onlineRound()));
      await tester.pump(const Duration(seconds: 50));
      expect(cubit.presenceCalls, isEmpty);
      expect(rooms.staleThresholds, isEmpty);

      changeLifecycle(tester, AppLifecycleState.resumed);
      await tester.pump();
      expect(cubit.presenceCalls, [true]);
      expect(rooms.staleThresholds, [90]);
    });

    for (final roundNumber in [2, 3]) {
      testWidgets('background presence during results of round $roundNumber', (
        tester,
      ) async {
        final cubit = _PresenceCubit(
          onlineLoaded(
            round: onlineRound(
              phase: GamePhase.results,
              roundNumber: roundNumber,
            ),
          ),
        );
        final rooms = _PresenceRooms();
        await tester.pumpWidget(_presenceScreen(cubit, rooms));
        changeLifecycle(tester, AppLifecycleState.inactive);
        await tester.pump();
        expect(cubit.presenceCalls, [true]);

        changeLifecycle(tester, AppLifecycleState.hidden);
        changeLifecycle(tester, AppLifecycleState.paused);
        changeLifecycle(tester, AppLifecycleState.detached);
        await tester.pump(const Duration(seconds: 50));
        expect(cubit.presenceCalls, [true, if (roundNumber == 3) false]);
        expect(rooms.staleThresholds, isEmpty);
      });
    }
  });

  group('host promotion', () {
    for (final (phase, expired, votesComplete, expectedReason) in [
      (GamePhase.hints, true, false, null),
      (GamePhase.voting, true, false, 'timer'),
      (GamePhase.voting, false, true, 'all_votes'),
      (GamePhase.voting, true, true, 'all_votes'),
      (GamePhase.hints, false, false, null),
      (GamePhase.voting, false, false, null),
      (GamePhase.results, true, true, null),
    ]) {
      testWidgets(
        '${phase.name} with expired=$expired and complete votes=$votesComplete',
        (tester) async {
          final round = onlineRound(
            phase: phase,
            submitted: votesComplete ? 4 : 0,
          ).copyWith(phaseEndTime: expired ? phase2Clock.now : null);
          final guest = onlineLoaded(round: round, me: 'p2');
          final cubit = FakeGameCubit(guest);
          await tester.pumpWidget(_screen(cubit));
          await tester.pump(const Duration(milliseconds: 100));
          expect(cubit.progressCalls, isEmpty);
          expect(cubit.finalizeCalls, isEmpty);

          final promoted = guest.gameState.copyWith(
            players: [
              for (final player in guest.gameState.players)
                Player(
                  id: player.id,
                  roomId: player.roomId,
                  userId: player.userId,
                  username: player.username,
                  score: player.score,
                  isHost: player.id == 'p2',
                ),
            ],
          );
          final expectedProgress = [
            if (phase == GamePhase.hints && expired) 'round-1',
          ];
          final expectedFinalize = [
            if (expectedReason != null) 'round-1:$expectedReason',
          ];
          cubit.push(GameLoaded(promoted));
          await tester.pump();
          expect(cubit.progressCalls, expectedProgress);
          expect(cubit.finalizeCalls, expectedFinalize);

          cubit.push(GameLoaded(promoted, nonFatalMessageId: 1));
          await tester.pump();
          if (expired && phase != GamePhase.results) {
            _timeUp(tester)();
            await tester.pump();
          }

          expect(cubit.progressCalls, expectedProgress);
          expect(cubit.finalizeCalls, expectedFinalize);
        },
      );
    }
  });

  testWidgets(
    'a failed timeout is retried while the same host phase is shown',
    (tester) async {
      final cubit = FakeGameCubit(onlineLoaded(round: onlineRound()));
      await tester.pumpWidget(_screen(cubit));
      await tester.pump(const Duration(milliseconds: 100));
      _timeUp(tester)();
      cubit.progressGate.completeError(StateError('temporary failure'));
      await tester.pump();
      cubit.progressGate = Completer<void>();
      await tester.pump(const Duration(seconds: 2));
      expect(cubit.progressCalls, ['round-1', 'round-1']);

      cubit.push(onlineLoaded(round: onlineRound(phase: GamePhase.voting)));
      cubit.progressGate.completeError(StateError('another failure'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 8));
      expect(cubit.progressCalls, hasLength(2));
    },
  );

  group('a refused timeout', () {
    GameLoaded withOnline(int online) => onlineLoaded(
      round: onlineRound(),
      players: [
        for (final (i, p) in onlinePlayers(4).indexed)
          Player(
            id: p.id,
            roomId: p.roomId,
            userId: p.userId,
            username: p.username,
            score: 0,
            isHost: p.isHost,
            isOnline: i < online,
          ),
      ],
    );

    testWidgets('for too few players warns once and waits for more', (
      tester,
    ) async {
      final cubit = _RefusingCubit(withOnline(1));
      await tester.pumpWidget(_screen(cubit));
      await tester.pump(const Duration(milliseconds: 100));
      _timeUp(tester)();
      await tester.pump();
      await tester.pump(const Duration(seconds: 40));
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 5));
      }
      expect(cubit.progressCalls, hasLength(1));
      expect(find.byType(SnackBar), findsNothing);

      cubit.refuse = false;
      cubit.push(withOnline(2));
      await tester.pump();
      expect(cubit.progressCalls, hasLength(2));
      cubit.push(onlineLoaded(round: onlineRound(phase: GamePhase.voting)));
      await tester.pump();
    });

    testWidgets('for another reason shows its message only once', (
      tester,
    ) async {
      final cubit = _RefusingCubit(withOnline(4))..code = AppErrorCode.network;
      await tester.pumpWidget(_screen(cubit));
      await tester.pump(const Duration(milliseconds: 100));
      _timeUp(tester)();
      await tester.pump();
      await tester.pump(const Duration(seconds: 16));
      for (var i = 0; i < 3; i++) {
        await tester.pump(const Duration(seconds: 5));
      }
      expect(cubit.progressCalls.length, greaterThan(2));
      expect(find.byType(SnackBar), findsNothing);
      cubit.push(onlineLoaded(round: onlineRound(phase: GamePhase.voting)));
      await tester.pump();
    });
  });

  testWidgets('the timer cannot advance hints once the game is in voting', (
    tester,
  ) async {
    // Rule 1: progressPhase finalizes voting when asked in the voting phase,
    // so a timer that fires late must never reach it.
    final cubit = FakeGameCubit(onlineLoaded(round: onlineRound()));
    await tester.pumpWidget(_screen(cubit));
    await tester.pump(const Duration(milliseconds: 100));
    final staleTimeUp = _timeUp(tester);

    cubit.push(onlineLoaded(round: onlineRound(phase: GamePhase.voting)));
    await tester.pump();
    staleTimeUp();
    await tester.pump();

    expect(cubit.progressCalls, isEmpty);
  });

  testWidgets('the button and the timer share one advance per round', (
    tester,
  ) async {
    final cubit = FakeGameCubit(onlineLoaded(round: onlineRound()));
    await tester.pumpWidget(_screen(cubit));
    await tester.pump(const Duration(milliseconds: 100));
    final timeUp = _timeUp(tester);

    await tester.tap(find.byTooltip('Vote now'));
    await settle(tester);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(cubit.progressCalls, ['round-1']);

    // Timer racing the tap, and a double tap on the timer: still one call.
    timeUp();
    timeUp();
    expect(cubit.progressCalls, ['round-1']);
  });

  for (final language in ['en', 'ar']) {
    testWidgets('reconnecting with the keyboard open keeps the input usable, '
        '$language', (tester) async {
      useScreen(tester, const Size(320, 640));
      tester.view.viewInsets = const FakeViewPadding(bottom: 280);
      addTearDown(tester.view.resetViewInsets);
      final loaded = onlineLoaded(round: onlineRound());
      await tester.pumpWidget(
        onlineRoundApp(
          cubit: FakeGameCubit(
            GameLoaded(loaded.gameState, isReconnecting: true),
          ),
          locale: Locale(language),
          textScale: 1.3,
          child: GameViewContent(roomId: 'room-1', roomRepository: _NoRooms()),
        ),
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      final notice = tester.getRect(
        find.byKey(const Key('game-reconnecting-feedback')),
      );
      final input = tester.getRect(find.byType(TextField));
      expect(input.top, greaterThan(0));
      expect(input.bottom, lessThanOrEqualTo(notice.top));
      expect(notice.bottom, lessThanOrEqualTo(640 - 280));
    });
  }

  testWidgets('only the host\'s timer advances the phase', (tester) async {
    final cubit = FakeGameCubit(onlineLoaded(round: onlineRound(), me: 'p2'));
    await tester.pumpWidget(_screen(cubit));
    await tester.pump(const Duration(milliseconds: 100));
    _timeUp(tester)();
    expect(cubit.progressCalls, isEmpty);
  });

  testWidgets('confirming a vote sends it once for the signed-in player', (
    tester,
  ) async {
    final cubit = FakeGameCubit(
      onlineLoaded(
        round: onlineRound(phase: GamePhase.voting),
        me: 'p3',
      ),
    );
    await tester.pumpWidget(_screen(cubit));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.byKey(const Key('suspect-p1')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    await tester.pump();
    expect(cubit.votes, ['round-1:p3:p1']);
  });

  testWidgets('the host finalizes once when the last vote arrives', (
    tester,
  ) async {
    final cubit = FakeGameCubit(
      onlineLoaded(round: onlineRound(phase: GamePhase.voting)),
    );
    await tester.pumpWidget(_screen(cubit));
    await tester.pump(const Duration(milliseconds: 100));
    cubit.push(
      onlineLoaded(
        round: onlineRound(
          phase: GamePhase.voting,
          votes: const {'p0': 'p1', 'p1': 'p2', 'p2': 'p1', 'p3': 'p1'},
        ),
      ),
    );
    await tester.pump();
    expect(cubit.finalizeCalls, ['round-1:all_votes']);
  });
}
