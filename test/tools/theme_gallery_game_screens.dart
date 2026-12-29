import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_data.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/game/presentation/round/round_result_view.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';
import 'package:guess_party/features/game/presentation/views/game_view.dart';
import 'package:guess_party/features/game/presentation/views/local_mode_game_screen.dart';
import 'package:guess_party/features/game/presentation/views/local_role_reveal_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_action_button.dart';
import 'package:guess_party/features/game/presentation/views/widgets/online_game_content.dart';
import 'package:guess_party/features/room/domain/repositories/room_repository.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../helpers/online_round_helpers.dart';
import '../helpers/stats_fakes.dart';
import 'theme_gallery_support.dart';

/// A game cubit that shows what it is given and asks nobody.
class _ShownCubit extends FakeGameCubit {
  _ShownCubit(super.initial);

  @override
  Future<void> loadGameState({
    required String roomId,
    required String currentPlayerId,
    Map<String, int>? preservedScores,
  }) async {}
}

class _Session implements AuthSessionService {
  @override
  String get currentUserId => 'u0';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoRooms implements RoomRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

/// A word with a picture, for the shared-device role card only.
const _pictured = Character(
  id: '38ce6106-f06f-4cc9-83da-b83435b80601',
  name: 'محمد صلاح',
  nameEn: 'Mohamed Salah',
  emoji: '⚽',
  category: 'football_players',
  difficulty: 'easy',
  isActive: true,
);

class _RevealRepository implements GameRepository {
  @override
  Future<Either<Failure, LocalRoleRevealData>> getLocalRoleRevealData({
    required String roomId,
  }) async => Right(
    LocalRoleRevealData(
      roundId: 'round-1',
      imposterPlayerId: 'p1',
      character: _pictured,
      players: onlinePlayers(4),
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) =>
      throw UnimplementedError('${invocation.memberName}');
}

GameLoaded _local(GamePhase phase, {Map<String, String?> votes = const {}}) {
  final loaded = onlineLoaded(
    round: onlineRound(phase: phase, votes: votes),
  );
  return GameLoaded(loaded.gameState.copyWith(gameMode: 'local'));
}

Future<void> _localScreen(
  WidgetTester tester,
  bool light,
  GamePhase phase,
) async {
  galleryView(tester);
  final cubit = _ShownCubit(_local(phase));
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      light,
      BlocProvider<GameCubit>.value(
        value: cubit,
        child: LocalModeGameScreen(roomId: 'room-1', session: _Session()),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 600));
}

/// [phase] of an online round, as player p0 sees it.
Future<void> _onlineRound(
  WidgetTester tester,
  bool light,
  GamePhase phase, {
  FakeChatRepository? chat,
  String? tapKey,
  Map<String, String?> votes = const {},
}) async {
  galleryView(tester);
  final state = onlineLoaded(
    round: onlineRound(phase: phase, votes: votes),
  );
  final repository = chat ?? FakeChatRepository();
  addTearDown(repository.incoming.close);
  await tester.pumpWidget(
    onlineRoundApp(
      cubit: FakeGameCubit(state),
      chat: repository,
      locale: galleryLocale,
      brightness: light ? Brightness.light : Brightness.dark,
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
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 1500));
  if (tapKey != null) {
    await tester.tap(find.byKey(Key(tapKey)));
    await tester.pump(const Duration(milliseconds: 400));
  }
}

FakeChatRepository _talk() => FakeChatRepository(
  messages: [
    chatMessageFrom('m1', 'p1', 'Player 1', 'بتتاكل ولا بتتشرب؟', asked: 'p2'),
    chatMessageFrom('m2', 'p2', 'Player 2', 'بتتاكل', reply: 'm1'),
    chatMessageFrom('m3', 'p3', 'Player 3', 'حجمها كبير؟'),
    chatMessageFrom('m4', 'p0', 'Player 0', 'لأ، صغيرة'),
  ],
);

Future<void> _revealStep(WidgetTester tester, bool light, int step) async {
  galleryView(tester);
  final cubit = LocalRoleRevealCubit(repository: _RevealRepository());
  addTearDown(cubit.close);
  await tester.pumpWidget(
    galleryApp(
      light,
      BlocProvider.value(
        value: cubit,
        child: const LocalRoleRevealScreen(roomId: 'room-1'),
      ),
    ),
  );
  await cubit.load('room-1');
  await tester.pumpAndSettle();
  final action = find.byType(RoleRevealActionButton);
  if (step >= 1) {
    await tester.tap(action);
    await tester.pumpAndSettle();
  }
  if (step >= 2) {
    // Scratch the whole cover, row by row, like a finger would.
    final cover = tester.getRect(find.byKey(const Key('scratch-cover')));
    for (var y = cover.top + 8; y < cover.bottom; y += 12) {
      await tester.dragFrom(
        Offset(cover.left + 4, y),
        Offset(cover.width - 8, 0),
      );
    }
    await tester.pumpAndSettle();
    await _decodeShownImages(tester);
  }
}

/// Decodes every picture on screen, at the size it asks, so the screenshot
/// does not catch it half loaded.
Future<void> _decodeShownImages(WidgetTester tester) async {
  final providers = [
    for (final image in tester.widgetList<Image>(find.byType(Image)))
      image.image,
  ];
  await tester.runAsync(() async {
    for (final provider in providers) {
      final done = Completer<void>();
      provider
          .resolve(ImageConfiguration.empty)
          .addListener(
            ImageStreamListener(
              (_, _) => done.complete(),
              onError: (_, _) => done.complete(),
            ),
          );
      await done.future;
    }
  });
  await tester.pumpAndSettle();
}

void addGameScreens() {
  galleryShot('06-role-reveal-1-pass-phone', (t, l) => _revealStep(t, l, 0));
  galleryShot('06-role-reveal-2-hidden', (t, l) => _revealStep(t, l, 1));
  galleryShot('06-role-reveal-3-shown', (t, l) => _revealStep(t, l, 2));
  galleryShot(
    '07-talk-one-phone',
    (t, l) => _localScreen(t, l, GamePhase.hints),
  );
  galleryShot(
    '08-vote-one-phone',
    (t, l) => _localScreen(t, l, GamePhase.voting),
  );
  galleryShot(
    '09-online-talk-chat',
    (t, l) => _onlineRound(t, l, GamePhase.hints, chat: _talk()),
  );
  galleryShot(
    '10-online-vote',
    (t, l) => _onlineRound(t, l, GamePhase.voting, tapKey: 'suspect-p2'),
  );
  galleryShot('11-round-result', (t, l) async {
    galleryView(t);
    await t.pumpWidget(
      onlineRoundApp(
        locale: galleryLocale,
        brightness: l ? Brightness.light : Brightness.dark,
        child: RoundResultView(
          round: onlineRound(
            phase: GamePhase.results,
            votes: const {'p0': 'p1', 'p2': 'p1', 'p3': 'p1', 'p1': 'p2'},
          ),
          players: onlinePlayers(4),
          playerScores: const {'p0': 10, 'p1': 25, 'p2': 15, 'p3': 0},
          totalRounds: 3,
          onLeave: () {},
          action: GameButton(label: 'الجولة الجاية', onPressed: () {}),
        ),
      ),
    );
    await t.pump(const Duration(milliseconds: 800));
  });
  galleryShot('12-game-over', (t, l) async {
    galleryView(t);
    await t.pumpWidget(
      galleryApp(
        l,
        GameOverView(
          players: [
            for (final (i, p) in onlinePlayers(4).indexed)
              Player(
                id: p.id,
                roomId: p.roomId,
                userId: p.userId,
                username: p.username,
                score: 30 - i * 7,
                isHost: p.isHost,
              ),
          ],
          playerScores: const {'p0': 30, 'p1': 23, 'p2': 16, 'p3': 9},
          gameMode: 'online',
          createPlayerStatsCubit: () => PlayerStatsCubit(
            repository: FakeStatsRepository(const Right(statsOneGame)),
            seenBadgesStore: FakeSeenBadgesStore(),
          ),
        ),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
  });
  galleryShot('30-loading', (t, l) async {
    galleryView(t);
    await t.pumpWidget(
      onlineRoundApp(
        cubit: FakeGameCubit(GameLoading()),
        locale: galleryLocale,
        brightness: l ? Brightness.light : Brightness.dark,
        child: GameViewContent(roomId: 'room-1', roomRepository: _NoRooms()),
      ),
    );
    await t.pump(const Duration(milliseconds: 600));
  });
  galleryShot('29-leave-game-dialog', (t, l) async {
    galleryView(t);
    final state = onlineLoaded(round: onlineRound());
    await t.pumpWidget(
      onlineRoundApp(
        cubit: FakeGameCubit(state),
        locale: galleryLocale,
        brightness: l ? Brightness.light : Brightness.dark,
        child: GameViewContent(roomId: 'room-1', roomRepository: _NoRooms()),
      ),
    );
    await t.pump(const Duration(milliseconds: 1500));
    await t.tap(find.byKey(const Key('round-leave')));
    await t.pump(const Duration(milliseconds: 500));
  });
}
