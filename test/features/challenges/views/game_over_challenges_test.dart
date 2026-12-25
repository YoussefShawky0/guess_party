import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/game/presentation/views/game_over_view.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../challenges_test_data.dart';

const _players = [
  Player(
    id: 'p1',
    roomId: 'room',
    userId: 'u1',
    username: 'Sam',
    score: 3,
    isHost: true,
  ),
  Player(
    id: 'p2',
    roomId: 'room',
    userId: 'u2',
    username: 'Guest',
    score: 1,
    isHost: false,
  ),
];

const _card = Key('new-challenges-card');

class _Built {
  final List<ChallengesCubit> cubits = [];
  int factoryCalls = 0;
}

Future<_Built> _pump(
  WidgetTester tester, {
  required FakeChallengesRepository repository,
  String gameMode = GameConstants.gameModeOnline,
  bool throwingFactory = false,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 2000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final built = _Built();

  await tester.pumpWidget(
    gameTestApp(
      locale: locale,
      textScale: textScale,
      home: GameOverView(
        players: _players,
        playerScores: const {'p1': 3, 'p2': 1},
        roomId: 'room',
        gameMode: gameMode,
        currentUserId: 'u1',
        createChallengesCubit: () {
          built.factoryCalls++;
          if (throwingFactory) throw StateError('boom');
          final cubit = ChallengesCubit(repository: repository);
          built.cubits.add(cubit);
          return cubit;
        },
      ),
    ),
  );
  // The background animates forever: never pumpAndSettle.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
  return built;
}

FakeChallengesRepository _answering(Map<String, Object?> json) =>
    FakeChallengesRepository()
      ..answer = Right(sampleChallenges(overrides: json));

void main() {
  setUpAll(loadGameFonts);

  testWidgets('an online game lists what it just earned', (tester) async {
    final repository = _answering({
      'newly_earned': ['spot_impostor'],
    });
    final built = await _pump(tester, repository: repository);

    expect(repository.calls, hasLength(1));
    expect(find.byKey(_card), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(_card),
        matching: find.text('Challenge complete!'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(_card),
        matching: find.text('Spot the imposter 2 times'),
      ),
      findsOneWidget,
    );
    // Only what is new, not the other two.
    expect(find.text('Play 5 rounds'), findsNothing);
    expect(built.factoryCalls, 1);
    expect(tester.takeException(), isNull);
  });

  testWidgets('several at once get a plural title', (tester) async {
    await _pump(
      tester,
      repository: _answering({
        'earned_count': 2,
        'challenges': [
          challengeJson('play_rounds', progress: 5, earned: true),
          challengeJson('spot_impostor', progress: 2, target: 2, earned: true),
          challengeJson('different_players', target: 3),
        ],
        'newly_earned': ['play_rounds', 'spot_impostor'],
      }),
    );

    expect(find.text('2 challenges complete!'), findsOneWidget);
    expect(find.text('Play 5 rounds'), findsOneWidget);
    expect(find.text('Spot the imposter 2 times'), findsOneWidget);
  });

  testWidgets('nothing new shows no card', (tester) async {
    await _pump(tester, repository: _answering({}));
    expect(find.byKey(_card), findsNothing);
  });

  testWidgets('only keys this app does not know show no card', (tester) async {
    await _pump(
      tester,
      repository: _answering({
        'earned_count': 2,
        'challenges': [
          challengeJson('play_rounds', progress: 5, earned: true),
          challengeJson('future_key', progress: 1, earned: true),
          challengeJson('different_players', target: 3),
        ],
        'newly_earned': ['future_key'],
      }),
    );
    expect(find.byKey(_card), findsNothing);
  });

  testWidgets('a failed load shows no card and no error', (tester) async {
    await _pump(
      tester,
      repository: FakeChallengesRepository()
        ..answer = failed(AppErrorCode.network),
    );

    expect(find.byKey(_card), findsNothing);
    expect(find.byType(SnackBar), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a factory that throws leaves the results alone', (tester) async {
    final built = await _pump(
      tester,
      repository: FakeChallengesRepository(),
      throwingFactory: true,
    );

    expect(built.factoryCalls, 1);
    expect(find.byKey(_card), findsNothing);
    expect(find.text('Sam'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a slow answer leaves the buttons usable meanwhile', (
    tester,
  ) async {
    final repository = FakeChallengesRepository();
    await _pump(tester, repository: repository);

    expect(repository.calls, hasLength(1));
    expect(find.byKey(_card), findsNothing);
    expect(find.text('Sam'), findsWidgets);

    repository.calls.single.complete(
      Right(
        sampleChallenges(
          overrides: {
            'newly_earned': ['spot_impostor'],
          },
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(_card), findsOneWidget);
  });

  testWidgets('Shared-Device Mode never asks and never shows it', (
    tester,
  ) async {
    final repository = _answering({
      'newly_earned': ['spot_impostor'],
    });
    final built = await _pump(
      tester,
      repository: repository,
      gameMode: GameConstants.gameModeLocal,
    );

    expect(built.factoryCalls, 0);
    expect(repository.calls, isEmpty);
    expect(find.byKey(_card), findsNothing);
  });

  testWidgets('the cubit is closed with the screen', (tester) async {
    final built = await _pump(
      tester,
      repository: _answering({
        'newly_earned': ['spot_impostor'],
      }),
    );
    expect(built.cubits.single.isClosed, isFalse);

    await tester.pumpWidget(const SizedBox());
    expect(built.cubits.single.isClosed, isTrue);
  });

  for (final locale in const [Locale('en'), Locale('ar')]) {
    testWidgets('the card fits 320 px at 1.3 text in ${locale.languageCode}', (
      tester,
    ) async {
      await _pump(
        tester,
        repository: _answering({
          'earned_count': 3,
          'challenges': [
            challengeJson('play_rounds', progress: 5, earned: true),
            challengeJson(
              'spot_impostor',
              progress: 2,
              target: 2,
              earned: true,
            ),
            challengeJson(
              'different_players',
              progress: 3,
              target: 3,
              earned: true,
            ),
          ],
          'newly_earned': ['play_rounds', 'spot_impostor', 'different_players'],
        }),
        locale: locale,
        textScale: 1.3,
        size: const Size(320, 700),
      );

      expect(find.byKey(_card), findsOneWidget);
      final rect = tester.getRect(find.byKey(_card));
      expect(rect.left, greaterThanOrEqualTo(0));
      expect(rect.right, lessThanOrEqualTo(320));
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Arabic card text', (tester) async {
    await _pump(
      tester,
      repository: _answering({
        'newly_earned': ['spot_impostor'],
      }),
      locale: const Locale('ar'),
    );

    expect(find.text('خلّصت تحدي!'), findsOneWidget);
    expect(find.text('اكشف الإمبوستر مرتين'), findsOneWidget);
  });
}
