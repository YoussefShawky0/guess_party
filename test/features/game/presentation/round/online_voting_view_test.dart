import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/online_voting_view.dart';
import 'package:guess_party/features/game/presentation/round/round_countdown.dart';
import 'package:guess_party/features/game/presentation/round/suspect_grid.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

class _Harness {
  _Harness({
    RoundInfo? round,
    this.isHost = true,
    this.finalizing = false,
    this.players = 4,
    this.hasPlayer = true,
  }) : round = round ?? onlineRound(phase: GamePhase.voting);

  final RoundInfo round;
  final bool isHost;
  final bool finalizing;
  final int players;
  final bool hasPlayer;
  final votes = <String>[];
  int skips = 0;
  int showResults = 0;

  late final cubit = FakeGameCubit(onlineLoaded(round: round));

  Widget app({int? messageIdOverride}) => onlineRoundApp(
    cubit: cubit,
    child: OnlineVotingView(
      key: const ValueKey('voting'),
      round: round,
      players: onlinePlayers(players),
      currentPlayer: hasPlayer ? onlinePlayers(players).first : null,
      nonFatalMessageId: messageIdOverride ?? 0,
      isHost: isHost,
      isFinalizingVoting: finalizing,
      wordCard: const SizedBox(height: 40),
      onVote: votes.add,
      onSkipVoting: () => skips++,
      onShowResults: () => showResults++,
      onTimeUp: () {},
      onLeave: () {},
    ),
  );
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets('candidates are the other players, never the voter', (
    tester,
  ) async {
    final h = _Harness(players: 5);
    await tester.pumpWidget(h.app());
    expect(find.byType(SuspectGrid), findsOneWidget);
    expect(find.byKey(const Key('suspect-p0')), findsNothing);
    for (final id in ['p1', 'p2', 'p3', 'p4']) {
      expect(find.byKey(Key('suspect-$id')), findsOneWidget);
    }
  });

  testWidgets('selecting then confirming sends one vote', (tester) async {
    // The strip made the stage taller: show every card, as a phone would.
    useScreen(tester, const Size(400, 1000));
    final h = _Harness();
    await tester.pumpWidget(h.app());

    // Nothing is picked: there is no confirm button to press.
    expect(
      find.byKey(const Key('online-confirm-vote')).hitTestable(),
      findsNothing,
    );
    expect(find.text('Tap the one you suspect'), findsOneWidget);

    await tester.tap(find.byKey(const Key('suspect-p3')));
    await tester.pump();
    expect(find.text('Confirm: Player 3'), findsOneWidget);
    expect(h.votes, isEmpty);

    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    // A second tap in the same frame must not send a second vote.
    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    await tester.pump();
    expect(h.votes, ['p3']);
  });

  testWidgets('while sending the grid and the button are locked', (
    tester,
  ) async {
    // Tall enough that every card is on screen and can really be tapped.
    useScreen(tester, const Size(400, 1000));
    final h = _Harness();
    await tester.pumpWidget(h.app());
    await tester.tap(find.byKey(const Key('suspect-p2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    await tester.pump();

    // The grid does not take picks any more, and choosing someone else
    // changes nothing.
    expect(
      tester.widget<SuspectGrid>(find.byType(SuspectGrid)).onSelect,
      isNull,
    );
    await tester.tap(find.byKey(const Key('suspect-p3')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    await tester.pump();
    expect(h.votes, ['p2']);
  });

  testWidgets('a failed vote (new message id) unlocks the button', (
    tester,
  ) async {
    final h = _Harness();
    await tester.pumpWidget(h.app());
    await tester.tap(find.byKey(const Key('suspect-p2')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    await tester.pump();
    expect(h.votes, ['p2']);

    await tester.pumpWidget(h.app(messageIdOverride: 1));
    await tester.tap(find.byKey(const Key('online-confirm-vote')));
    await tester.pump();
    expect(h.votes, ['p2', 'p2']);
  });

  testWidgets('no vote counts are shown before the result', (tester) async {
    // Rule 5: others already voted, two of them for Player 1.
    final h = _Harness(
      round: onlineRound(
        phase: GamePhase.voting,
        votes: const {'p1': 'p2', 'p2': 'p1', 'p3': 'p1'},
        submitted: 3,
      ),
    );
    await tester.pumpWidget(h.app());
    expect(find.textContaining(RegExp(r'\d+ votes?\b')), findsNothing);
    expect(find.textContaining('Votes ('), findsNothing);
    // Only the progress count shows, never whom the votes went to.
    expect(find.text('3 of 4 voted'), findsOneWidget);

    // After my own vote only the progress shows, not who got what.
    final voted = _Harness(
      round: onlineRound(
        phase: GamePhase.voting,
        votes: const {'p0': 'p1', 'p2': 'p1'},
        required: 4,
      ),
    );
    await tester.pumpWidget(voted.app());
    expect(find.byType(SuspectGrid), findsNothing);
    expect(find.text('Your vote is in'), findsOneWidget);
    expect(find.text('Waiting for 2'), findsOneWidget);
    expect(find.textContaining(RegExp(r'\d+ votes?\b')), findsNothing);
    // Everyone's face shows once and alike, whether they got votes or not.
    for (final player in onlinePlayers(4)) {
      expect(find.text(player.username), findsOneWidget);
    }
    final faces = tester.widgetList<PlayerAvatar>(find.byType(PlayerAvatar));
    expect(faces, hasLength(4));
    expect(faces.map((face) => face.size).toSet(), hasLength(1));
    expect(find.byKey(const Key('online-confirm-vote')), findsNothing);
  });

  testWidgets('there is exactly one countdown on the screen', (tester) async {
    await tester.pumpWidget(_Harness().app());
    expect(find.byType(RoundCountdown), findsOneWidget);
  });

  testWidgets('the host can finish with the votes in, after confirming', (
    tester,
  ) async {
    final h = _Harness();
    await tester.pumpWidget(h.app());
    await tester.tap(find.byKey(const Key('online-host-skip-control')));
    await settle(tester);
    expect(find.text('Skip voting?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(h.skips, 0);

    await tester.tap(find.byKey(const Key('online-host-skip-control')));
    await settle(tester);
    await tester.tap(find.text('Skip'));
    await settle(tester);
    expect(h.skips, 1);
  });

  testWidgets('a guest has no skip control', (tester) async {
    await tester.pumpWidget(_Harness(isHost: false).app());
    expect(find.byKey(const Key('online-host-skip-control')), findsNothing);
  });

  testWidgets('with every vote in the host shows the result, guests wait', (
    tester,
  ) async {
    final full = onlineRound(
      phase: GamePhase.voting,
      votes: const {'p0': 'p1', 'p1': 'p2', 'p2': 'p1', 'p3': 'p1'},
    );
    final host = _Harness(round: full);
    await tester.pumpWidget(host.app());
    expect(find.text('Everyone voted!'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voting-show-results')));
    await tester.pump();
    expect(host.showResults, 1);

    await tester.pumpWidget(_Harness(round: full, finalizing: true).app());
    expect(find.text('Finalizing Results...'), findsOneWidget);
    await tester.tap(find.byKey(const Key('voting-show-results')));
    await tester.pump();
    expect(host.showResults, 1);

    await tester.pumpWidget(_Harness(round: full, isHost: false).app());
    expect(find.byKey(const Key('voting-show-results')), findsNothing);
    expect(find.text('All votes in! Waiting for host...'), findsOneWidget);
  });

  testWidgets('an unresolved player sees a syncing note, not a grid', (
    tester,
  ) async {
    await tester.pumpWidget(_Harness(hasPlayer: false).app());
    expect(find.byType(SuspectGrid), findsNothing);
    expect(find.text('Syncing player info... Please wait.'), findsOneWidget);
  });
}
