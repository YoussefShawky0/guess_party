import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/features/game/presentation/round/online_voting_view.dart';
import 'package:guess_party/features/game/presentation/round/shared_voting_view.dart';
import 'package:guess_party/features/game/presentation/round/suspect_grid.dart';
import 'package:guess_party/features/game/presentation/round/vote_confirm_slot.dart';
import 'package:guess_party/features/game/presentation/round/voter_faces.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

enum _Mode { online, shared }

/// What a screen shows, as a list of strings: two screens that differ only in
/// whom the votes went to must have the same one.
List<String> _fingerprint(WidgetTester tester) => [
  for (final text in tester.widgetList<Text>(find.byType(Text)))
    'text:${text.data ?? text.textSpan?.toPlainText()}',
  for (final o in tester.widgetList<Opacity>(find.byType(Opacity)))
    'opacity:${o.opacity}',
  'ticks:${find.byIcon(Icons.check).evaluate().length}',
  for (final m in tester.widgetList<Material>(find.byType(Material)))
    if (m.shape is RoundedRectangleBorder)
      'edge:${(m.shape! as RoundedRectangleBorder).side.color}',
];

class _Screen {
  _Screen(
    this.mode, {
    this.count = 4,
    this.playersOverride,
    this.locale = 'en',
    this.scale = 1,
    this.voteTargets = const {},
    this.voterIds,
    this.hasVoted = false,
    this.required,
    this.submitted,
    this.isHost = true,
    this.skip = true,
  });

  final _Mode mode;
  final int count;
  final List<Player>? playersOverride;
  final String locale;
  final double scale;

  /// voter id -> the id they voted for.
  final Map<String, String> voteTargets;
  final Set<String>? voterIds;
  final bool hasVoted;
  final int? required;
  final int? submitted;
  final bool isHost;
  final bool skip;
  final Widget wordCard = const SizedBox(key: Key('word-card'), height: 40);

  final votes = <String>[];
  Completer<bool> pending = Completer<bool>();

  List<Player> get players => playersOverride ?? onlinePlayers(count);

  RoundInfo get round {
    final votes = {...voteTargets, if (hasVoted) 'p0': 'p1'};
    return onlineRound(
      phase: GamePhase.voting,
      required: required ?? count,
      votes: votes,
      submitted: submitted,
    ).copyWith(voterIds: voterIds);
  }

  Widget app() => onlineRoundApp(
    cubit: FakeGameCubit(onlineLoaded(round: round, playerCount: count)),
    locale: Locale(locale),
    textScale: scale,
    child: switch (mode) {
      _Mode.online => OnlineVotingView(
        key: const ValueKey('voting'),
        round: round,
        players: players,
        currentPlayer: players.first,
        nonFatalMessageId: 0,
        isHost: isHost,
        isFinalizingVoting: false,
        wordCard: wordCard,
        onVote: votes.add,
        onSkipVoting: () {},
        onShowResults: () {},
        onTimeUp: () {},
        onLeave: () {},
      ),
      _Mode.shared => SharedVotingView(
        round: round,
        players: players,
        onLeave: () {},
        onTimeUp: () {},
        onSecond: (_) {},
        onVote: (voter, suspect) {
          votes.add('$voter>$suspect');
          return pending.future;
        },
        onSkipVoting: skip ? () {} : null,
        onShowResult: () {},
      ),
    },
  );
}

Finder _tile(String id) => find.byKey(Key('suspect-$id'));

Color _edge(WidgetTester tester, String id) {
  final material = tester.widget<Material>(
    find.descendant(of: _tile(id), matching: find.byType(Material)).first,
  );
  return (material.shape! as RoundedRectangleBorder).side.color;
}

Finder get _confirm => find.descendant(
  of: find.byType(VoteConfirmSlot),
  matching: find.byType(GameButton),
);

/// Ticks on the cards (the phase strip has its own).
Finder get _gridTicks => find.descendant(
  of: find.byType(SuspectGrid),
  matching: find.byIcon(Icons.check),
);

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pump();
}

const _strings = {
  'en': (
    step: 'Step 3 of 4: Vote',
    tap: 'Tap the one you suspect',
    confirm: 'Confirm, or tap someone else',
  ),
  'ar': (
    step: 'الخطوة 3 من 4: التصويت',
    tap: 'مين عليه الشك؟',
    confirm: 'أكّد، أو دوس على حد تاني',
  ),
};

String _count(String locale, int done, int total) =>
    locale == 'en' ? '$done of $total voted' : 'صوّت $done من $total';

void main() {
  setUpAll(loadGameFonts);

  for (final mode in _Mode.values) {
    for (final count in [4, 8]) {
      for (final locale in ['en', 'ar']) {
        for (final small in [false, true]) {
          final name =
              '${mode.name} voting, $count players, $locale'
              '${small ? ', 320x568 at 2.0' : ''}';
          testWidgets(name, (tester) async {
            useScreen(
              tester,
              small ? const Size(320, 568) : const Size(360, 780),
            );
            final s = _Screen(
              mode,
              count: count,
              locale: locale,
              scale: small ? 2 : 1,
              // A few others have voted already.
              voteTargets: mode == _Mode.shared
                  ? const {}
                  : {'p1': 'p2', 'p2': 'p1'},
              submitted: mode == _Mode.shared ? 0 : 2,
            );
            final text = _strings[locale]!;
            final handle = tester.ensureSemantics();
            await tester.pumpWidget(s.app());
            expect(tester.takeException(), isNull);

            // Where we are.
            expect(find.bySemanticsLabel(text.step), findsOneWidget);
            // What to do, in one gold line.
            expect(find.text(text.tap), findsOneWidget);
            expect(find.text(text.confirm), findsNothing);

            // What can be pressed: every card, with a clear outline.
            final ids = [for (var i = 1; i < count; i++) 'p$i'];
            for (final id in ids) {
              expect(_edge(tester, id), AppColors.primaryLight, reason: id);
            }
            // No dead button: nothing to confirm yet, but the space is kept.
            expect(_confirm.hitTestable(), findsNothing);
            final done = mode == _Mode.shared ? 0 : 2;
            expect(find.text(_count(locale, done, count)), findsOneWidget);
            final slot = tester.getSize(find.byType(VoteConfirmSlot));

            await _tap(tester, _tile('p3'));
            expect(find.text(text.confirm), findsOneWidget);
            expect(find.text(text.tap), findsNothing);
            expect(_edge(tester, 'p3'), AppColors.rewardGold);
            for (final id in ids.where((id) => id != 'p3')) {
              expect(_edge(tester, id), isNot(AppColors.primaryLight));
            }
            expect(
              find.descendant(
                of: _tile('p3'),
                matching: find.byIcon(Icons.check),
              ),
              findsOneWidget,
            );
            expect(_gridTicks, findsOneWidget);
            // The others stay pressable: picking again moves the pick.
            await _tap(tester, _tile('p2'));
            expect(_edge(tester, 'p2'), AppColors.rewardGold);
            expect(_edge(tester, 'p3'), isNot(AppColors.rewardGold));

            // The button took its reserved place: nothing jumped.
            expect(_confirm.hitTestable(), findsOneWidget);
            expect(tester.getSize(find.byType(VoteConfirmSlot)), slot);
            expect(find.text(_count(locale, done, count)), findsNothing);

            // Sending: nothing looks pressable and nothing can be picked.
            await tester.tap(_confirm);
            await tester.pump();
            expect(s.votes, hasLength(1));
            expect(
              tester.widget<SuspectGrid>(find.byType(SuspectGrid)).onSelect,
              isNull,
            );
            for (final id in ids) {
              expect(_edge(tester, id), isNot(AppColors.primaryLight));
            }
            // The cards that were not picked stay calm: sending does not
            // brighten them back into looking pressable.
            for (final id in ids.where((id) => id != 'p2')) {
              final dim = tester.widget<Opacity>(
                find
                    .descendant(of: _tile(id), matching: find.byType(Opacity))
                    .first,
              );
              expect(dim.opacity, lessThan(1), reason: id);
            }
            expect(tester.takeException(), isNull);
            handle.dispose();
          });
        }
      }
    }
  }

  for (final mode in _Mode.values) {
    testWidgets(
      '${mode.name} Arabic vote fits a 20-character name at 320 px',
      (tester) async {
        const name = 'عبدالرحمنعبدالرحمنمي';
        expect(name.characters, hasLength(20));
        useScreen(tester, const Size(320, 640));
        await tester.pumpWidget(
          _Screen(
            mode,
            locale: 'ar',
            scale: 1.3,
            playersOverride: onlinePlayers(4, longName: name),
          ).app(),
        );
        expect(find.bySemanticsLabel(RegExp('أكّد صوتك')), findsNothing);

        await _tap(tester, _tile('p2'));
        await tester.ensureVisible(_confirm);
        await tester.pump();
        final button = tester.widget<GameButton>(_confirm);
        expect(button.label, '${name.characters.take(13)}… الإمبوستر!');
        final label = find.descendant(
          of: _confirm,
          matching: find.text(button.label),
        );
        expect(
          tester.renderObject<RenderParagraph>(label).didExceedMaxLines,
          isFalse,
        );
        expect(tester.getRect(label).left, greaterThanOrEqualTo(0));
        expect(tester.getRect(label).right, lessThanOrEqualTo(320));
        expect(_confirm.hitTestable(), findsOneWidget);
        expect(
          find.bySemanticsLabel('أكّد صوتك: $name الإمبوستر'),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
      },
      semanticsEnabled: true,
    );
  }

  group('shared device', () {
    testWidgets('avatar beside "your turn", privacy line kept', (tester) async {
      useScreen(tester, const Size(360, 780));
      await tester.pumpWidget(
        _Screen(_Mode.shared, voteTargets: const {'p0': 'p1'}).app(),
      );
      final face = tester.getRect(find.byType(PlayerAvatar).first);
      final title = tester.getRect(find.text('Your turn, Player 1'));
      expect(face.top, lessThan(title.bottom));
      expect(face.bottom, greaterThan(title.top));
      expect(face.right, lessThan(title.left));
      expect(find.text('Nobody else looks at the screen'), findsOneWidget);
    });

    testWidgets('everyone voted: four faces stand in one row', (tester) async {
      useScreen(tester, const Size(360, 780));
      await tester.pumpWidget(
        _Screen(
          _Mode.shared,
          voteTargets: {for (var i = 0; i < 4; i++) 'p$i': 'p1'},
          submitted: 4,
        ).app(),
      );
      final faces = find.descendant(
        of: find.byType(VoterFaces),
        matching: find.byType(PlayerAvatar),
      );
      expect(faces, findsNWidgets(4));
      expect({
        for (var i = 0; i < 4; i++) tester.getTopLeft(faces.at(i)).dy,
      }, hasLength(1));
    });

    testWidgets('the finish-early action is there only when it exists', (
      tester,
    ) async {
      await tester.pumpWidget(_Screen(_Mode.shared).app());
      expect(find.text('Finish with these votes'), findsOneWidget);
      await tester.pumpWidget(_Screen(_Mode.shared, skip: false).app());
      expect(find.byType(TextButton), findsNothing);
    });

    testWidgets('the pick is gone between voters', (tester) async {
      useScreen(tester, const Size(360, 780));
      final first = _Screen(_Mode.shared);
      await tester.pumpWidget(first.app());
      await _tap(tester, _tile('p2'));
      expect(_edge(tester, 'p2'), AppColors.rewardGold);

      // Same screen, next voter (p0 has voted).
      final next = _Screen(_Mode.shared, voteTargets: const {'p0': 'p2'});
      await tester.pumpWidget(next.app());
      await tester.pump();
      expect(_gridTicks, findsNothing);
      expect(find.text('Tap the one you suspect'), findsOneWidget);
      expect(_confirm.hitTestable(), findsNothing);
    });
  });

  group('online, after my vote', () {
    for (final count in [4, 8]) {
      for (final locale in ['en', 'ar']) {
        for (final small in [false, true]) {
          testWidgets(
            '$count players, $locale${small ? ', 320x568 at 2.0' : ''}',
            (tester) async {
              useScreen(
                tester,
                small ? const Size(320, 568) : const Size(360, 780),
              );
              final s = _Screen(
                _Mode.online,
                count: count,
                locale: locale,
                scale: small ? 2 : 1,
                hasVoted: true,
                voteTargets: const {'p2': 'p1'},
                voterIds: const {'p0', 'p2'},
                submitted: 2,
              );
              await tester.pumpWidget(s.app());
              expect(tester.takeException(), isNull);
              final ar = locale == 'ar';
              expect(
                find.text(ar ? 'صوتك وصل' : 'Your vote is in'),
                findsOneWidget,
              );
              expect(
                find.text(
                  ar ? 'مفيش حاجة عليك دلوقتي' : 'Nothing left for you to do',
                ),
                findsOneWidget,
              );
              expect(
                find.text(
                  ar ? 'مستنيين ${count - 2}' : 'Waiting for ${count - 2}',
                ),
                findsOneWidget,
              );
              expect(find.byType(SuspectGrid), findsNothing);
              expect(
                find.byKey(const Key('online-confirm-vote')),
                findsNothing,
              );

              // Voted: green tick and "voted"; the others dimmed, "thinking".
              expect(find.text(ar ? 'صوّت' : 'Voted'), findsNWidgets(2));
              expect(
                find.text(ar ? 'بيفكر' : 'Thinking'),
                findsNWidgets(count - 2),
              );
              for (var i = 0; i < count; i++) {
                final face = find.byKey(Key('voter-p$i'));
                final voted = i == 0 || i == 2;
                expect(
                  find.descendant(of: face, matching: find.byIcon(Icons.check)),
                  voted ? findsOneWidget : findsNothing,
                  reason: 'p$i',
                );
                final dim = tester.widget<Opacity>(
                  find.descendant(of: face, matching: find.byType(Opacity)),
                );
                expect(dim.opacity, voted ? 1 : lessThan(1), reason: 'p$i');
              }
            },
          );
        }
      }
    }

    testWidgets('the word card is still on the screen', (tester) async {
      await tester.pumpWidget(
        _Screen(_Mode.online, hasVoted: true, voterIds: const {'p0'}).app(),
      );
      expect(find.byKey(const Key('word-card')), findsOneWidget);
    });

    testWidgets('an older server: only the count, no ticks, no dimming', (
      tester,
    ) async {
      await tester.pumpWidget(
        _Screen(_Mode.online, hasVoted: true, submitted: 2).app(),
      );
      expect(find.text('Waiting for 2'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(VoterFaces),
          matching: find.byIcon(Icons.check),
        ),
        findsNothing,
      );
      expect(find.text('Voted'), findsNothing);
      expect(find.text('Thinking'), findsNothing);
      for (final o in tester.widgetList<Opacity>(
        find.descendant(
          of: find.byKey(const Key('voter-p1')),
          matching: find.byType(Opacity),
        ),
      )) {
        expect(o.opacity, 1);
      }
    });

    testWidgets('my face does not say voted when I did not vote', (
      tester,
    ) async {
      // Everyone the server needs has voted, but I was not one of them.
      await tester.pumpWidget(
        _Screen(
          _Mode.online,
          required: 3,
          submitted: 3,
          voterIds: const {'p1', 'p2', 'p3'},
        ).app(),
      );
      expect(
        find.descendant(
          of: find.byKey(const Key('voter-p0')),
          matching: find.byIcon(Icons.check),
        ),
        findsNothing,
      );
      expect(find.text('Voted'), findsNWidgets(3));
    });

    testWidgets('an offline player is not waited for', (tester) async {
      // Four faces, but the server requires three votes and has two.
      await tester.pumpWidget(
        _Screen(
          _Mode.online,
          hasVoted: true,
          required: 3,
          submitted: 2,
          voterIds: const {'p0', 'p1'},
        ).app(),
      );
      expect(find.text('Waiting for 1'), findsOneWidget);
      expect(find.text('Thinking'), findsNWidgets(2));
    });

    testWidgets('all voted: the host has one button, the others wait', (
      tester,
    ) async {
      final host = _Screen(
        _Mode.online,
        hasVoted: true,
        voterIds: const {'p0', 'p1', 'p2', 'p3'},
        submitted: 4,
      );
      await tester.pumpWidget(host.app());
      expect(find.byKey(const Key('voting-show-results')), findsOneWidget);
      expect(find.text('All votes in! Waiting for host...'), findsNothing);
      expect(find.byKey(const Key('online-host-skip-control')), findsNothing);

      await tester.pumpWidget(
        _Screen(
          _Mode.online,
          isHost: false,
          hasVoted: true,
          voterIds: const {'p0', 'p1', 'p2', 'p3'},
          submitted: 4,
        ).app(),
      );
      expect(find.byKey(const Key('voting-show-results')), findsNothing);
      expect(find.text('All votes in! Waiting for host...'), findsOneWidget);
    });
  });

  group('no vote target is ever shown before the result', () {
    // Two games that differ only in whom everyone voted for.
    Future<List<String>> shot(
      WidgetTester tester,
      _Mode mode,
      String target, {
      bool hasVoted = false,
      int submitted = 3,
      Set<String>? ids,
    }) async {
      useScreen(tester, const Size(360, 1000));
      final votes = {'p1': target, 'p2': target, 'p3': target};
      await tester.pumpWidget(
        _Screen(
          mode,
          voteTargets: mode == _Mode.shared ? {'p0': target} : votes,
          hasVoted: hasVoted,
          submitted: mode == _Mode.shared ? 1 : submitted,
          voterIds: ids,
        ).app(),
      );
      await tester.pump();
      final texts = _fingerprint(tester);
      expect(
        texts.where(
          (t) => RegExp(r'\d+ votes?\b|voted for|votes for').hasMatch(t),
        ),
        isEmpty,
      );
      return texts;
    }

    for (final mode in _Mode.values) {
      testWidgets('${mode.name}: picking looks the same', (tester) async {
        final a = await shot(tester, mode, 'p1');
        final b = await shot(tester, mode, 'p2');
        // Every card looks alike, wherever the votes went.
        expect(a, b);
        expect(_gridTicks, findsNothing);
      });
    }

    testWidgets('online: waiting looks the same', (tester) async {
      Future<List<String>> waiting(String target) => shot(
        tester,
        _Mode.online,
        target,
        hasVoted: true,
        ids: const {'p0', 'p1', 'p2'},
      );
      expect(await waiting('p1'), await waiting('p3'));
    });

    testWidgets('online: everyone voted looks the same', (tester) async {
      Future<List<String>> all(String target) => shot(
        tester,
        _Mode.online,
        target,
        hasVoted: true,
        submitted: 4,
        ids: const {'p0', 'p1', 'p2', 'p3'},
      );
      expect(await all('p1'), await all('p3'));
    });

    testWidgets('shared: everyone voted looks the same', (tester) async {
      Future<List<String>> all(String target) async {
        useScreen(tester, const Size(360, 1000));
        await tester.pumpWidget(
          _Screen(
            _Mode.shared,
            voteTargets: {for (var i = 0; i < 4; i++) 'p$i': target},
            submitted: 4,
          ).app(),
        );
        await tester.pump();
        return _fingerprint(tester);
      }

      expect(await all('p1'), await all('p2'));
    });
  });
}
