import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/game/presentation/views/game_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/character_card.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

class _NoRooms implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

Widget _screen(FakeGameCubit cubit) => onlineRoundApp(
  cubit: cubit,
  child: GameViewContent(roomId: 'room-1', roomRepository: _NoRooms()),
);

VoidCallback _timeUp(WidgetTester tester) =>
    tester.widget<RoundCountdown>(find.byType(RoundCountdown)).onTimeUp;

void main() {
  setUpAll(loadGameFonts);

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

      await tester.tap(find.byType(CharacterCard));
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

    await tester.tap(find.text('Vote now'));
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
