import '../../../../helpers/critical_layout.dart';

import 'dart:async';

import 'package:dartz/dartz.dart' show Either, Right;
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_data.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/game/presentation/views/local_role_reveal_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_action_button.dart';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/domain/entities/game_state.dart'
    as entity;
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/game/presentation/round/suspect_grid.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/talk_lamp.dart';
import 'package:guess_party/features/game/presentation/views/local_mode_game_screen.dart';
import 'package:guess_party/features/game/presentation/views/widgets/game_loading_indicator.dart';
import 'package:guess_party/features/game/presentation/round/round_result_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_test_fixtures.dart';
import '../../../../helpers/game_ui_helpers.dart';

const _secret = Character(
  id: 'character',
  name: 'Secret character name',
  emoji: '',
  category: 'fictional',
  difficulty: 'easy',
  isActive: true,
);

final _leave = find.byKey(const Key('round-leave'));
final _primary = find.byType(GameButton);
final _grid = find.byType(SuspectGrid);

void main() {
  setUpAll(loadGameFonts);
  late _RoundCubit cubit;

  setUp(() => cubit = _RoundCubit());
  tearDown(() => cubit.close());

  final screen = LocalModeGameScreen(roomId: 'room-1', session: _Session());

  Future<void> mount(
    WidgetTester tester, {
    String language = 'en',
    double scale = 1,
    bool dark = true,
  }) => tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      locale: Locale(language),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: BlocProvider<GameCubit>.value(value: cubit, child: screen),
    ),
  );

  AppLocalizations strings(WidgetTester tester) => tester.element(_leave).l10n;
  GameButton action(WidgetTester tester) => tester.widget<GameButton>(_primary);

  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets('critical layout $size at $scale in ${locale.languageCode}', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(size);
      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final phase in GamePhase.values) {
        final round = _round(phase, count: 10);
        cubit.emit(
          GameLoaded(
            _game(round, count: 10).copyWith(
              players: [
                for (final player in _players(10))
                  Player(
                    id: player.id,
                    roomId: player.roomId,
                    userId: player.userId,
                    username: wideName,
                    score: 0,
                    isHost: player.isHost,
                    isOnline: true,
                  ),
              ],
            ),
          ),
        );
        await mount(tester, language: locale.languageCode, scale: scale);
        await tester.pump();
        // Voting has no confirm button until someone is picked.
        if (phase != GamePhase.voting) {
          await expectReachableAction(tester, _primary, size);
        }
        if (phase == GamePhase.voting) {
          final suspect = find.byKey(const Key('suspect-p2'));
          await expectReachableAction(tester, suspect, size);
          await tester.tap(suspect);
          await tester.pump();
          await expectReachableAction(tester, _primary, size);
        }
      }
    });
  }

  for (final count in [4, 10]) {
    for (final outcome in ['no ballots', 'tie', 'same suspect']) {
      testWidgets('shared flow with $count players and $outcome', (
        tester,
      ) async {
        final repository = _SharedRevealRepository(count);
        final reveal = LocalRoleRevealCubit(repository: repository);
        addTearDown(reveal.close);
        final router = GoRouter(
          initialLocation: AppRoutes.roomRoleReveal('room-1'),
          routes: [
            GoRoute(
              path: AppRoutes.roomRoleRevealTemplate,
              builder: (_, _) => BlocProvider.value(
                value: reveal,
                child: const LocalRoleRevealScreen(roomId: 'room-1'),
              ),
            ),
            GoRoute(
              path: AppRoutes.roomLocalGameTemplate,
              builder: (_, _) => screen,
            ),
            GoRoute(
              path: AppRoutes.roomGameOverTemplate,
              builder: (_, state) {
                final data = state.extra! as Map<String, Object>;
                final players = data['players']! as List<Player>;
                return Scaffold(
                  body: Text('Final scores for ${players.length}'),
                );
              },
            ),
          ],
        );
        addTearDown(router.dispose);
        final round = _round(
          GamePhase.hints,
          count: count,
        ).copyWith(id: 'round-3', roundNumber: 3);
        cubit.show(round, count: count);
        await tester.pumpWidget(
          MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) =>
                BlocProvider<GameCubit>.value(value: cubit, child: child!),
          ),
        );
        await reveal.load('room-1');
        await tester.pumpAndSettle();
        final revealAction = find.byType(RoleRevealActionButton);
        final semantics = tester.ensureSemantics();
        try {
          for (var i = 0; i < count; i++) {
            await tester.tap(revealAction);
            await tester.pumpAndSettle();
            final label = tester.element(revealAction).l10n.scratchToReveal;
            tester.semantics.tap(find.semantics.byLabel(label));
            await tester.pumpAndSettle();
            await tester.tap(revealAction);
            await tester.pumpAndSettle();
          }
        } finally {
          semantics.dispose();
        }
        expect(repository.extensions, 1);
        expect(find.byType(LocalModeGameScreen), findsOneWidget);
        expect(find.text(_secret.name), findsNothing);
        await tester.tap(_primary);
        expect(cubit.progressCalls, ['round-3']);

        final voting = round.copyWith(phase: GamePhase.voting);
        final ballot = <String, String?>{};
        cubit.show(voting, count: count);
        await tester.pump();
        if (outcome != 'no ballots') {
          for (var i = 1; i <= count; i++) {
            final target = outcome == 'tie'
                ? (i.isOdd ? 4 : 1)
                : (i == 4 ? 1 : 4);
            final suspect = find.byKey(Key('suspect-p$target'));
            await tester.ensureVisible(suspect);
            await tester.pump();
            await tester.tap(suspect);
            await tester.pump();
            final confirm = action(tester).onPressed!;
            confirm();
            confirm();
            expect(cubit.votes.length, i);
            expect(cubit.votes.last, ('round-3', 'p$i', 'p$target'));
            ballot['p$i'] = 'p$target';
            cubit.show(
              voting.copyWith(
                playerVotes: Map.of(ballot),
                submittedVoteCount: ballot.length,
              ),
              count: count,
            );
            await tester.pump();
          }
          await tester.tap(_primary);
          expect(cubit.finalizeCalls, [('round-3', 'all_votes')]);
        } else {
          cubit.now = voting.phaseEndTime;
          await tester.pump(const Duration(seconds: 1));
          expect(cubit.finalizeCalls, [('round-3', 'timer')]);
        }
        cubit.show(
          voting.copyWith(
            phase: GamePhase.results,
            playerVotes: Map.of(ballot),
            submittedVoteCount: ballot.length,
          ),
          count: count,
        );
        await tester.pump();
        final l10n = strings(tester);
        expect(
          find.text(
            outcome == 'same suspect'
                ? l10n.roundImposterCaught
                : l10n.roundImposterEscaped,
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.roundWordWas(_secret.name)), findsOneWidget);
        await tester.tap(_primary);
        await tester.pumpAndSettle();
        expect(find.text('Final scores for $count'), findsOneWidget);
      });
    }
  }

  testWidgets('hints seat everyone in order and keep secrets off screen', (
    tester,
  ) async {
    cubit.show(_round(GamePhase.hints).copyWith(roundNumber: 2));
    await mount(tester);
    final l10n = strings(tester);
    expect(find.text(l10n.roundOf(2, 3)), findsOneWidget);
    expect(find.text(l10n.roundTalkTitle), findsOneWidget);
    expect(find.byType(TalkLamp), findsOneWidget);
    expect(
      tester.getCenter(find.text('Player 2')).dx,
      lessThan(tester.getCenter(find.text('Player 3')).dx),
    );
    expect(find.text(_secret.name), findsNothing);
    expect(_grid, findsNothing);
    expect(find.byType(RoundCountdown), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });

  testWidgets('shared vote selection is cleared on inactive', (tester) async {
    cubit.show(_round(GamePhase.voting));
    await mount(tester);
    await tester.tap(find.byKey(const Key('suspect-p2')));
    await tester.pump();
    expect(tester.widget<SuspectGrid>(_grid).selectedId, 'p2');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pump();
    expect(tester.widget<SuspectGrid>(_grid).selectedId, isNull);
    expect(action(tester).onPressed, isNull);
  });

  testWidgets('slow hints advance coalesces the button, double tap and timer', (
    tester,
  ) async {
    final hints = _round(
      GamePhase.hints,
    ).copyWith(phaseEndTime: cubit.now.add(const Duration(seconds: 2)));
    cubit.show(hints);
    cubit.advance = Completer<void>();
    await mount(tester);
    final finish = action(tester).onPressed!;
    finish();
    finish();
    cubit.now = hints.phaseEndTime;
    await tester.pump(const Duration(seconds: 2));
    expect(cubit.progressCalls, ['round-1']);
    expect(action(tester).onPressed, isNull);
    cubit.show(_round(GamePhase.voting));
    cubit.advance!.complete();
    await tester.pump();
    finish();
    expect(cubit.progressCalls, ['round-1']);
    expect(find.byType(RoundCountdown), findsOneWidget);
    expect(cubit.finalizeCalls, isEmpty);
  });

  testWidgets('expired hints advances once on mount and permits retry', (
    tester,
  ) async {
    cubit.show(_round(GamePhase.hints).copyWith(phaseEndTime: cubit.now));
    cubit.advance = Completer<void>();
    await mount(tester);
    expect(cubit.progressCalls, ['round-1']);
    cubit.advance!.complete();
    await tester.pump();
    await tester.pump();
    await tester.tap(_primary);
    expect(cubit.progressCalls, ['round-1', 'round-1']);
    await tester.pump();
  });

  testWidgets('voting uses the first missing voter and hides earlier votes', (
    tester,
  ) async {
    cubit.show(
      _round(
        GamePhase.voting,
      ).copyWith(playerVotes: const {'p1': 'p4'}, submittedVoteCount: 1),
    );
    await mount(tester);
    final l10n = strings(tester);
    expect(find.text(l10n.roundYourTurn('Player 2')), findsOneWidget);
    expect(find.text(l10n.roundVotedCount(1, 4)), findsOneWidget);
    expect(find.byKey(const Key('suspect-p2')), findsNothing);
    expect(tester.widget<SuspectGrid>(_grid).selectedId, isNull);
    expect(find.text('1'), findsNothing);
    expect(find.text(l10n.voteCountPlural(1)), findsNothing);
    expect(find.text(_secret.name), findsNothing);
    expect(action(tester).onPressed, isNull);

    await tester.tap(find.byKey(const Key('suspect-p3')));
    await tester.pump();
    expect(action(tester).label, l10n.roundConfirmVote('Player 3'));
    await tester.tap(_primary);
    expect(cubit.votes, [('round-1', 'p2', 'p3')]);
    await tester.pump();
    expect(action(tester).onPressed, isNull);
    cubit.show(
      _round(GamePhase.voting).copyWith(
        playerVotes: const {'p1': 'p4', 'p2': 'p3'},
        submittedVoteCount: 2,
      ),
    );
    await tester.pump();
    expect(find.text(l10n.roundYourTurn('Player 3')), findsOneWidget);
    // The next voter has picked nothing: no confirm button, the count shows.
    expect(_primary.hitTestable(), findsNothing);
    expect(find.text(l10n.roundVotedCount(2, 4)), findsOneWidget);
    expect(tester.widget<SuspectGrid>(_grid).selectedId, isNull);
    expect(find.text(l10n.roundConfirmVote('Player 3')), findsNothing);
  });

  testWidgets('vote unlocks on rejection or ten seconds after acceptance', (
    tester,
  ) async {
    cubit.show(_round(GamePhase.voting));
    await mount(tester);
    await tester.tap(find.byKey(const Key('suspect-p2')));
    await tester.pump();
    final confirm = action(tester).onPressed!;
    cubit.vote = Completer<bool>();
    confirm();
    confirm();
    await tester.pump(const Duration(seconds: 11));
    expect(cubit.votes, hasLength(1));
    expect(action(tester).onPressed, isNull);
    expect(tester.widget<SuspectGrid>(_grid).onSelect, isNull);
    cubit.vote!.complete(false);
    await tester.pump();
    expect(action(tester).onPressed, isNotNull);
    cubit.vote = Completer<bool>();
    await tester.tap(_primary);
    cubit.vote!.complete(true);
    await tester.pump();
    await tester.pump(const Duration(seconds: 9, milliseconds: 999));
    expect(action(tester).onPressed, isNull);
    await tester.pump(const Duration(milliseconds: 1));
    expect(action(tester).onPressed, isNotNull);
    await tester.tap(_primary);
    expect(cubit.votes, List.filled(3, ('round-1', 'p1', 'p2')));
    await tester.pump();
    cubit.show(_round(GamePhase.voting).copyWith(id: 'round-2'));
    await tester.pump();
    expect(tester.widget<SuspectGrid>(_grid).selectedId, isNull);
    expect(action(tester).onPressed, isNull);
  });

  testWidgets('all-voted action waits for the authoritative required count', (
    tester,
  ) async {
    final voting = _round(GamePhase.voting).copyWith(
      playerVotes: const {'p1': 'p2', 'p2': 'p1', 'p3': 'p1', 'p4': 'p1'},
      submittedVoteCount: 4,
      requiredVoteCount: 5,
    );
    cubit.show(voting);
    await mount(tester);
    final l10n = strings(tester);
    expect(find.text(l10n.roundAllVoted), findsOneWidget);
    expect(find.text(l10n.roundAllVotedHelp), findsOneWidget);
    expect(_grid, findsNothing);
    expect(action(tester).onPressed, isNull);
    cubit.show(voting.copyWith(requiredVoteCount: 0));
    await tester.pump();
    expect(action(tester).onPressed, isNull);
    cubit.show(voting.copyWith(requiredVoteCount: 4, playerVotes: const {}));
    await tester.pumpAndSettle();
    expect(_grid, findsNothing);
    expect(action(tester).label, l10n.roundShowResult);
    expect(action(tester).onPressed, isNotNull);
    await tester.tap(find.text(l10n.roundShowResult));
    await tester.pump();
    expect(cubit.finalizeCalls, [('round-1', 'all_votes')]);
  });

  for (final count in [4, 10]) {
    testWidgets(
      'shared vote deadline fires once on resume with $count players',
      (tester) async {
        final voting = _round(GamePhase.voting, count: count);
        cubit.show(voting, count: count);
        await mount(tester);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        cubit.now = voting.phaseEndTime.add(const Duration(seconds: 1));
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(cubit.finalizeCalls, [('round-1', 'timer')]);
        await tester.pump(const Duration(seconds: 5));
        expect(cubit.finalizeCalls, [('round-1', 'timer')]);
      },
    );
  }

  testWidgets('voting expiry still auto-finalizes once', (tester) async {
    cubit.show(_round(GamePhase.voting).copyWith(phaseEndTime: cubit.now));
    await mount(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(cubit.finalizeCalls, [('round-1', 'timer')]);
  });

  testWidgets(
    'voting skip keeps cancel and sends host_skip after confirmation',
    (tester) async {
      cubit.show(_round(GamePhase.voting));
      await mount(tester);
      final l10n = strings(tester);
      final skip = find.text(l10n.roundSkipVoting);
      await tester.tap(skip);
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.skipPhaseConfirmation(l10n.resultsPhase)),
        findsOneWidget,
      );
      await tester.tap(find.text(l10n.cancel));
      await tester.pumpAndSettle();
      expect(cubit.finalizeCalls, isEmpty);
      await tester.tap(skip);
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ElevatedButton, l10n.skip));
      await tester.pumpAndSettle();
      expect(cubit.finalizeCalls, [('round-1', 'host_skip')]);
    },
  );

  testWidgets('warnings appear once per nonfatal message ID', (tester) async {
    final round = _round(GamePhase.hints);
    final game = _game(round);
    cubit.show(round);
    await mount(tester);
    void warn(int id, {bool reconnecting = false}) => cubit.emit(
      GameLoaded(
        game,
        nonFatalError: AppErrorCode.wrongPhase,
        nonFatalMessageId: id,
        isReconnecting: reconnecting,
      ),
    );

    warn(1);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    final messenger = ScaffoldMessenger.of(tester.element(_leave));
    messenger.removeCurrentSnackBar();
    await tester.pumpAndSettle();
    warn(1, reconnecting: true);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    warn(2);
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsOneWidget);
    messenger.removeCurrentSnackBar();
    await tester.pumpAndSettle();
  });

  testWidgets('shared result stays open when the app loses focus', (
    tester,
  ) async {
    cubit.show(_round(GamePhase.results));
    await mount(tester);
    final verdict = find.byKey(const Key('result-imposter-face'));
    expect(verdict, findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    addTearDown(
      () => tester.binding.handleAppLifecycleStateChanged(
        AppLifecycleState.resumed,
      ),
    );
    await tester.pump();
    expect(verdict, findsOneWidget);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(verdict, findsOneWidget);
  });

  testWidgets('the final leaderboard button ends the game only once', (
    tester,
  ) async {
    cubit
      ..show(_round(GamePhase.results).copyWith(roundNumber: 3))
      ..finish = Completer<bool>();
    await mount(tester);
    final action = find.byKey(const Key('shared-device-results-action'));
    expect(find.text(strings(tester).viewFinalLeaderboard), findsOneWidget);

    await tester.tap(action);
    await tester.pump();
    await tester.tap(action, warnIfMissed: false);
    await tester.pump();

    expect(cubit.finishCalls, hasLength(1));
    expect(tester.widget<GameButton>(action).onPressed, isNull);
  });

  testWidgets('results require both pieces of reveal data', (tester) async {
    final round = _round(GamePhase.results);
    cubit.show(round.copyWith(character: null));
    await mount(tester);
    expect(find.text(strings(tester).roundResultTitle(1)), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(RoundCountdown), findsNothing);
    expect(find.byType(AppBar), findsNothing);
    cubit.show(round.copyWith(imposterPlayerId: null));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    cubit.show(round);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byType(RoundResultView), findsOneWidget);
    expect(find.byKey(const Key('result-imposter-face')), findsOneWidget);
    expect(action(tester).label, strings(tester).roundNext);
  });

  testWidgets('status screens retain the leave control and error retry', (
    tester,
  ) async {
    cubit.emit(GameLoading());
    await mount(tester);
    expect(find.byType(GameLoadingIndicator), findsOneWidget);
    expect(_leave, findsOneWidget);
    cubit.emit(const GameError(AppErrorCode.roundNotFound));
    await tester.pumpAndSettle();
    expect(find.byType(ErrorScreen), findsOneWidget);
    expect(_leave, findsOneWidget);
    await tester.tap(find.text(strings(tester).retry));
    expect(cubit.loads, [('room-1', 'local-user')]);
    cubit.emit(
      GameLoaded(_game(_round(GamePhase.hints)).copyWith(players: [])),
    );
    await tester.pump();
    expect(find.text(strings(tester).waitingForPlayers), findsOneWidget);
    expect(_leave, findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
    ScaffoldMessenger.of(tester.element(_leave)).removeCurrentSnackBar();
    await tester.pumpAndSettle();
  });

  group('frames on a shared phone', () {
    // Every seat has a frame on the server's row; only the account owner's
    // own seat ('local-user') may show it.
    List<Player> framedSeats() => [
      for (final (i, player) in _players(4).indexed)
        Player(
          id: player.id,
          roomId: player.roomId,
          userId: i == 1 ? 'local-user' : player.userId,
          username: player.username,
          score: 0,
          isHost: player.isHost,
          frameId: FrameId.laurel,
        ),
    ];

    final frameImages = find.byWidgetPredicate(
      (widget) =>
          widget is Image &&
          widget.image is AssetImage &&
          (widget.image as AssetImage).assetName.startsWith('assets/frames/'),
    );

    for (final phase in GamePhase.values) {
      testWidgets('only the owner wears one in ${phase.name}', (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        cubit.emit(
          GameLoaded(_game(_round(phase)).copyWith(players: framedSeats())),
        );
        await mount(tester);
        await tester.pump();

        expect(frameImages, findsWidgets);
        for (final element in frameImages.evaluate()) {
          final avatar = tester.widget<PlayerAvatar>(
            find
                .ancestor(
                  of: find.byWidget(element.widget),
                  matching: find.byType(PlayerAvatar),
                )
                .first,
          );
          expect(avatar.name, 'Player 2', reason: avatar.name);
        }
      });
    }

    testWidgets('the final scores keep the other seats plain too', (
      tester,
    ) async {
      List<Player>? finalPlayers;
      final router = GoRouter(
        initialLocation: '/shared',
        routes: [
          GoRoute(path: '/shared', builder: (_, _) => screen),
          GoRoute(
            path: AppRoutes.roomGameOverTemplate,
            builder: (_, state) {
              final data = state.extra! as Map<String, Object>;
              finalPlayers = data['players']! as List<Player>;
              return const Scaffold(body: Text('Final scores'));
            },
          ),
        ],
      );
      addTearDown(router.dispose);
      cubit.show(_round(GamePhase.results));
      await tester.pumpWidget(
        MaterialApp.router(
          routerConfig: router,
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) =>
              BlocProvider<GameCubit>.value(value: cubit, child: child!),
        ),
      );
      await tester.pump();

      cubit.emit(GameEnded(players: framedSeats(), playerScores: const {}));
      await tester.pumpAndSettle();

      expect(find.text('Final scores'), findsOneWidget);
      expect(
        {for (final player in finalPlayers!) player.username: player.frameId},
        {
          'Player 1': FrameId.plain,
          'Player 2': FrameId.laurel,
          'Player 3': FrameId.plain,
          'Player 4': FrameId.plain,
        },
      );
    });
  });
  testWidgets('stage and system back both ask before leaving', (tester) async {
    cubit.show(_round(GamePhase.hints));
    final router = GoRouter(
      initialLocation: '/shared',
      routes: [
        GoRoute(path: '/shared', builder: (_, _) => screen),
        GoRoute(
          path: AppRoutes.home,
          builder: (_, _) => const Scaffold(body: Text('Home route')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.darkTheme,
        routerConfig: router,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) =>
            BlocProvider<GameCubit>.value(value: cubit, child: child!),
      ),
    );
    final l10n = strings(tester);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    await tester.tap(find.text(l10n.stay));
    await tester.pumpAndSettle();
    expect(cubit.leftEarly, 0);
    await tester.tap(_leave);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(AlertDialog),
        matching: find.text(l10n.leave),
      ),
    );
    await tester.pumpAndSettle();
    expect(cubit.leftEarly, 1);
    expect(find.text('Home route'), findsOneWidget);
  });

  group('end the game from the leave dialog', () {
    final endGame = find.byKey(const Key('local-leave-end-game'));

    Future<void> mountRouted(
      WidgetTester tester, {
      String language = 'en',
      double scale = 1,
    }) async {
      final router = GoRouter(
        initialLocation: '/shared',
        routes: [
          GoRoute(path: '/shared', builder: (_, _) => screen),
          GoRoute(
            path: AppRoutes.roomGameOverTemplate,
            builder: (_, _) => const Scaffold(body: Text('Game over route')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.darkTheme,
          locale: Locale(language),
          routerConfig: router,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(scale)),
            child: BlocProvider<GameCubit>.value(value: cubit, child: child!),
          ),
        ),
      );
    }

    // Timed pumps: spinners (loading screen, busy button) never settle.
    Future<void> settle(WidgetTester tester) async {
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    Future<void> openDialog(WidgetTester tester) async {
      await tester.tap(_leave);
      await settle(tester);
    }

    testWidgets('ends the game and lands on Game Over', (tester) async {
      cubit.show(_round(GamePhase.voting));
      await mountRouted(tester);
      await openDialog(tester);
      expect(find.text(strings(tester).endGameShowScores), findsOneWidget);
      await tester.tap(endGame);
      await tester.pumpAndSettle();
      expect(cubit.finishCalls, ['room-1']);
      expect(cubit.leftEarly, 0);
      expect(find.text('Game over route'), findsOneWidget);
    });

    testWidgets('the choice stays locked while the game is ending', (
      tester,
    ) async {
      cubit
        ..show(_round(GamePhase.hints))
        ..finish = Completer<bool>();
      await mountRouted(tester);
      await openDialog(tester);
      await tester.tap(endGame);
      await settle(tester);
      await openDialog(tester);
      expect(tester.widget<GameButton>(endGame).onPressed, isNull);
      await tester.tap(endGame, warnIfMissed: false);
      await tester.pump();
      expect(cubit.finishCalls, ['room-1']);
      await tester.tap(find.byKey(const Key('local-leave-stay')));
      await settle(tester);
      cubit.finish!.complete(true);
      await tester.pumpAndSettle();
      expect(find.text('Game over route'), findsOneWidget);
    });

    testWidgets('a refusal keeps the game open and unlocks the choice', (
      tester,
    ) async {
      cubit
        ..show(_round(GamePhase.hints))
        ..finish = Completer<bool>();
      await mountRouted(tester);
      await openDialog(tester);
      await tester.tap(endGame);
      await settle(tester);
      cubit.finish!.complete(false);
      await settle(tester);
      expect(find.text('Game over route'), findsNothing);
      expect(_leave, findsOneWidget);
      await openDialog(tester);
      expect(tester.widget<GameButton>(endGame).onPressed, isNotNull);
    });

    testWidgets('is not offered before the game has loaded', (tester) async {
      cubit.emit(GameLoading());
      await mountRouted(tester);
      await openDialog(tester);
      expect(endGame, findsNothing);
      expect(find.byKey(const Key('local-leave-leave')), findsOneWidget);
    });

    for (final language in ['ar', 'en']) {
      testWidgets('the dialog fits 320x568 at text scale 2.0 in $language', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(const Size(320, 568));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        cubit.show(_round(GamePhase.hints));
        await mountRouted(tester, language: language, scale: 2);
        await openDialog(tester);
        expect(tester.takeException(), isNull);
        for (final key in [
          'local-leave-end-game',
          'local-leave-leave',
          'local-leave-stay',
        ]) {
          final choice = find.byKey(Key(key));
          await tester.ensureVisible(choice);
          await settle(tester);
          expect(tester.getSize(choice).height, greaterThanOrEqualTo(48));
        }
        expect(tester.takeException(), isNull);
      });
    }
  });

  for (final count in [4, 10]) {
    for (final (size, scale) in [
      (const Size(320, 640), 1.3),
      (const Size(360, 800), 1.0),
      (const Size(320, 640), 2.0),
    ]) {
      for (final language in ['ar', 'en']) {
        for (final dark in [false, true]) {
          testWidgets(
            'rounds fit $count seats, $size at $scale, $language, dark=$dark',
            (tester) async {
              await tester.binding.setSurfaceSize(size);
              addTearDown(() => tester.binding.setSurfaceSize(null));
              cubit.show(_round(GamePhase.hints, count: count), count: count);
              await mount(tester, language: language, scale: scale, dark: dark);
              final l10n = strings(tester);
              expect(find.byType(RoundCountdown), findsOneWidget);
              expect(find.byType(TalkLamp), findsOneWidget);
              expect(tester.takeException(), isNull);
              final first = tester.getCenter(find.text('Player 1'));
              final second = tester.getCenter(find.text('Player 2'));
              expect(
                language == 'ar' ? first.dx > second.dx : first.dx < second.dx,
                isTrue,
              );
              if (count == 10) {
                // The cards tilt, so the centres match only to rounding.
                expect(
                  tester.getCenter(find.text('Player 5')).dy,
                  closeTo(first.dy, 0.01),
                );
                expect(
                  tester.getCenter(find.text('Player 6')).dy,
                  greaterThan(first.dy),
                );
              }
              final actionY = tester
                  .getCenter(find.text(l10n.roundFinishTalking))
                  .dy;
              await tester.drag(
                find.byType(SingleChildScrollView),
                const Offset(0, -300),
              );
              await tester.pump();
              expect(
                tester.getCenter(find.text(l10n.roundFinishTalking)).dy,
                actionY,
              );
              expect(tester.takeException(), isNull);
              cubit.show(_round(GamePhase.voting, count: count), count: count);
              await tester.idle();
              await tester.pump();
              expect(find.byType(RoundCountdown), findsOneWidget);
              expect(
                tester.widget<SuspectGrid>(_grid).candidates,
                hasLength(count - 1),
              );
              expect(tester.takeException(), isNull);
              cubit.show(
                _round(GamePhase.voting, count: count).copyWith(
                  playerVotes: {
                    for (final player in _players(count)) player.id: 'p1',
                  },
                  submittedVoteCount: count,
                ),
                count: count,
              );
              await tester.idle();
              await tester.pump();
              expect(find.text(l10n.roundAllVoted), findsOneWidget);
              expect(tester.takeException(), isNull);
              cubit.show(_round(GamePhase.results, count: count), count: count);
              await tester.idle();
              await tester.pump();
              expect(find.byType(RoundResultView), findsOneWidget);
              expect(tester.takeException(), isNull);
            },
          );
        }
      }
    }
  }
}

List<Player> _players(int count) => [
  for (var i = 1; i <= count; i++)
    Player(
      id: 'p$i',
      roomId: 'room-1',
      userId: 'user$i',
      username: 'Player $i',
      score: 0,
      isHost: i == 1,
      isOnline: true,
    ),
];

RoundInfo _round(GamePhase phase, {int count = 4}) =>
    phase2Round(phase: phase).copyWith(
      playerIds: _players(count).map((player) => player.id).toList(),
      requiredVoteCount: count,
      imposterPlayerId: 'p4',
      character: _secret,
    );

entity.GameState _game(RoundInfo round, {int count = 4}) => phase2GameState(
  round: round,
).copyWith(players: _players(count), currentPlayerId: 'p1', gameMode: 'local');

class _Session extends Fake implements AuthSessionService {
  @override
  String get currentUserId => 'local-user';
}

class _Repository extends Fake implements GameRepository {}

class _SharedRevealRepository extends Fake implements GameRepository {
  _SharedRevealRepository(this.count);

  final int count;
  int extensions = 0;

  @override
  Future<Either<Failure, LocalRoleRevealData>> getLocalRoleRevealData({
    required String roomId,
  }) async => Right(
    LocalRoleRevealData(
      roundId: 'round-3',
      imposterPlayerId: 'p4',
      character: _secret,
      players: _players(count),
    ),
  );

  @override
  Future<Either<Failure, void>> extendLocalRoleReveal({
    required String roundId,
    required int seconds,
  }) async {
    extensions++;
    return const Right(null);
  }
}

class _Clock extends Fake implements ServerClock {}

class _RoundCubit extends GameCubit {
  _RoundCubit()
    : super(
        gameRepository: _Repository(),
        timeSyncService: TimeSyncService(_Clock()),
      );

  DateTime now = phase2Clock.now;
  final progressCalls = <String>[];
  final finalizeCalls = <(String, String)>[];
  final votes = <(String, String, String)>[];
  final loads = <(String, String)>[];
  Completer<void>? advance;
  Completer<bool>? vote;
  Completer<bool>? finish;
  final finishCalls = <String>[];
  int leftEarly = 0;

  @override
  DateTime get serverNow => now;

  void show(RoundInfo round, {int count = 4}) =>
      emit(GameLoaded(_game(round, count: count)));

  @override
  Future<bool> progressPhase(String roundId) async {
    progressCalls.add(roundId);
    await advance?.future;
    return true;
  }

  @override
  Future<bool> finalizeVoting(String roundId, String reason) async {
    finalizeCalls.add((roundId, reason));
    return true;
  }

  @override
  Future<bool> sendVote({
    required String roundId,
    required String voterId,
    required String votedPlayerId,
  }) async {
    votes.add((roundId, voterId, votedPlayerId));
    return await vote?.future ?? true;
  }

  @override
  Future<void> loadGameState({
    required String roomId,
    required String currentPlayerId,
    Map<String, int>? preservedScores,
  }) async {
    loads.add((roomId, currentPlayerId));
  }

  @override
  Future<bool> finishGame(String roomId) async {
    finishCalls.add(roomId);
    final finished = await finish?.future ?? true;
    if (!finished) return false;
    final game = (state as GameLoaded).gameState;
    emit(GameEnded(players: game.players, playerScores: game.playerScores));
    return true;
  }

  @override
  void trackLeftEarly() => leftEarly++;
}
