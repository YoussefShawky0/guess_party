import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/online_voting_view.dart';
import 'package:guess_party/features/game/presentation/round/suspect_grid.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/crew_row.dart';
import 'package:guess_party/features/game/presentation/round/voter_faces.dart';
import 'package:guess_party/features/game/presentation/views/widgets/character_card.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

Widget _grid(int candidates, {String? selected, String locale = 'en'}) =>
    onlineRoundApp(
      locale: Locale(locale),
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SuspectGrid(
            candidates: onlinePlayers(candidates + 1).skip(1).toList(),
            selectedId: selected,
            onSelect: (_) {},
          ),
        ),
      ),
    );

double _contrast(Color a, Color b) {
  final hi = a.computeLuminance() > b.computeLuminance() ? a : b;
  final lo = identical(hi, a) ? b : a;
  return (hi.computeLuminance() + 0.05) / (lo.computeLuminance() + 0.05);
}

Widget _voting({
  required int players,
  required bool voted,
  Brightness brightness = Brightness.dark,
  Set<String>? ids,
  Widget? card,
}) {
  final round = onlineRound(
    phase: GamePhase.voting,
    required: players,
    votes: voted ? const {'p0': 'p1'} : const {},
  ).copyWith(voterIds: ids);
  return onlineRoundApp(
    brightness: brightness,
    cubit: FakeGameCubit(onlineLoaded(round: round, playerCount: players)),
    child: OnlineVotingView(
      round: round,
      players: onlinePlayers(players),
      currentPlayer: onlinePlayers(players).first,
      nonFatalMessageId: 0,
      isHost: true,
      isFinalizingVoting: false,
      wordCard:
          card ??
          CharacterCard(
            isImposter: false,
            word: 'Cat',
            hidden: false,
            onToggle: () {},
          ),
      onVote: (_) {},
      onSkipVoting: () {},
      onShowResults: () {},
      onTimeUp: () {},
      onLeave: () {},
    ),
  );
}

void main() {
  setUpAll(loadGameFonts);

  for (final locale in ['en', 'ar']) {
    for (final (count, selected) in [
      (2, null),
      (3, 'p1'),
      (5, null),
      (7, 'p2'),
    ]) {
      testWidgets('cards centre face and name: $count, $locale, $selected', (
        tester,
      ) async {
        useScreen(tester, const Size(360, 780));
        await tester.pumpWidget(
          _grid(count, selected: selected, locale: locale),
        );
        for (var i = 1; i <= count; i++) {
          final tile = find.byKey(Key('suspect-p$i'));
          final middle = tester.getCenter(tile).dx;
          expect(
            tester
                .getCenter(
                  find.descendant(
                    of: tile,
                    matching: find.byType(PlayerAvatar),
                  ),
                )
                .dx,
            closeTo(middle, 1),
            reason: 'face p$i',
          );
          expect(
            tester
                .getCenter(
                  find.descendant(of: tile, matching: find.byType(Text)),
                )
                .dx,
            closeTo(middle, 1),
            reason: 'name p$i',
          );
        }
      });
    }
  }

  testWidgets('the picked card keeps the normal fill', (tester) async {
    await tester.pumpWidget(_grid(3, selected: 'p1'));
    Color? fill(String id) => tester
        .widget<Material>(
          find
              .descendant(
                of: find.byKey(Key('suspect-$id')),
                matching: find.byType(Material),
              )
              .first,
        )
        .color;
    expect(fill('p1'), fill('p2'));
  });

  for (final brightness in Brightness.values) {
    testWidgets('the quiet action is readable in $brightness', (tester) async {
      await tester.pumpWidget(
        _voting(players: 4, voted: false, brightness: brightness),
      );
      final button = tester.widget<TextButton>(
        find.byKey(const Key('online-host-skip-control')),
      );
      final text = button.style!.foregroundColor!.resolve({})!;
      final page = Theme.of(
        tester.element(find.byKey(const Key('online-host-skip-control'))),
      ).scaffoldBackgroundColor;
      expect(_contrast(text, page), greaterThanOrEqualTo(4.5));
    });
  }

  group('voter faces', () {
    Future<List<double>> rows(WidgetTester tester, int count) async {
      useScreen(tester, const Size(360, 780));
      final ids = {for (var i = 0; i < count; i++) 'p$i'};
      await tester.pumpWidget(
        onlineRoundApp(
          child: SizedBox(
            width: 328,
            child: VoterFaces(players: onlinePlayers(count), voted: ids),
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      return [
        for (var i = 0; i < count; i++)
          tester.getTopLeft(find.byKey(Key('voter-p$i'))).dy,
      ];
    }

    testWidgets('four are in one row', (tester) async {
      expect((await rows(tester, 4)).toSet(), hasLength(1));
    });

    testWidgets('five wrap as 3 and 2, eight as 4 and 4', (tester) async {
      final five = await rows(tester, 5);
      expect(five.where((y) => y == five.first), hasLength(3));
      final eight = await rows(tester, 8);
      expect(eight.where((y) => y == eight.first), hasLength(4));
      expect(eight.toSet(), hasLength(2));
    });
  });

  group('with the real word card', () {
    for (final count in [4, 8]) {
      testWidgets('$count players after my vote, 360x780', (tester) async {
        useScreen(tester, const Size(360, 780));
        await tester.pumpWidget(
          _voting(
            players: count,
            voted: true,
            ids: {for (var i = 0; i < count ~/ 2; i++) 'p$i'},
          ),
        );
        expect(tester.takeException(), isNull);
        final scroll = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        final crew = find.byType(CrewRow);
        final lastFace = tester
            .getBottomLeft(find.byKey(Key('voter-p${count - 1}')))
            .dy;
        if (count == 4) {
          // Message, card, faces and crew all show without scrolling.
          expect(scroll.position.maxScrollExtent, 0);
          expect(crew, findsOneWidget);
        }
        if (crew.evaluate().isNotEmpty) {
          expect(lastFace, lessThanOrEqualTo(tester.getTopLeft(crew).dy));
        }
        expect(find.byType(CharacterCard), findsOneWidget);
      });
    }
  });
}
