import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/server_clock.dart';
import 'package:guess_party/core/utils/time_sync_service.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/game_cubit.dart';
import 'package:guess_party/features/game/presentation/round/shared_hints_view.dart';
import 'package:guess_party/features/game/presentation/round/phase_strip.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/crew_row.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/table_scene.dart';
import 'package:guess_party/features/game/presentation/round/talk_table/talk_lamp.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../../../helpers/game_test_fixtures.dart';
import '../../../../../helpers/game_ui_helpers.dart';

const _longName = 'Abdelrahman Mohamed Ali'; // 20+ characters
const _longArabic = 'عبدالرحمن محمد علي السيد';

class _Repository extends Fake implements GameRepository {}

class _Clock extends Fake implements ServerClock {}

class _Cubit extends GameCubit {
  _Cubit()
    : super(
        gameRepository: _Repository(),
        timeSyncService: TimeSyncService(_Clock()),
      );

  @override
  DateTime get serverNow => phase2Clock.now;
}

List<Player> _players(
  int count, {
  bool long = false,
  bool arabic = false,
  List<String>? names,
}) => [
  for (var i = 1; i <= count; i++)
    Player(
      id: 'p$i',
      roomId: 'room-1',
      userId: 'user$i',
      username:
          names?[i - 1] ??
          (long ? (arabic ? '$_longArabic $i' : '$_longName $i') : 'P$i'),
      score: 0,
      isHost: i == 1,
      isOnline: true,
    ),
];

void main() {
  setUpAll(loadGameFonts);
  late _Cubit cubit;
  var finished = 0;
  var timeUps = 0;
  FutureOr<void> Function()? onFinish;

  setUp(() {
    cubit = _Cubit();
    finished = 0;
    timeUps = 0;
    onFinish = () => finished++;
  });
  tearDown(() => cubit.close());

  Future<void> mount(
    WidgetTester tester, {
    int count = 5,
    bool long = false,
    String language = 'en',
    double scale = 1,
    bool reduced = false,
    bool expired = false,
    bool disabled = false,
    List<String>? names,
    Size size = const Size(360, 800),
  }) async {
    await tester.binding.setSurfaceSize(size);
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      gameTestApp(
        locale: Locale(language),
        textScale: scale,
        disableAnimations: reduced,
        home: Scaffold(
          body: BlocProvider<GameCubit>.value(
            value: cubit,
            child: SharedHintsView(
              round: phase2Round().copyWith(
                phaseEndTime: expired
                    ? phase2Clock.now
                    : phase2Clock.now.add(
                        const Duration(minutes: 4, seconds: 7),
                      ),
              ),
              players: _players(
                count,
                long: long,
                arabic: language == 'ar',
                names: names,
              ),
              totalRounds: 5,
              onLeave: () {},
              onFinishTalking: disabled ? null : () => onFinish?.call(),
              onTimeUp: () => timeUps++,
              onSecond: (_) {},
            ),
          ),
        ),
      ),
    );
  }

  final button = find.byType(GameButton);
  final crew = find.byType(CrewRow);
  double crewTop(WidgetTester tester) => tester
      .getTopLeft(find.descendant(of: crew, matching: find.byType(Image)).first)
      .dy;

  testWidgets('the lamp shows the time and announces it once', (tester) async {
    final handle = tester.ensureSemantics();
    await mount(tester);
    expect(find.text('4:07'), findsOneWidget);
    final l10n = tester.element(button).l10n;
    expect(find.bySemanticsLabel(l10n.timeRemaining(247)), findsOneWidget);
    expect(find.byType(TalkLamp), findsOneWidget);
    handle.dispose();
  });

  testWidgets('no speaking order and nobody starts', (tester) async {
    await mount(tester);
    expect(find.textContaining('Start'), findsNothing);
    expect(find.textContaining('order'), findsNothing);
  });

  testWidgets('the crew ducks first, then the call comes once', (tester) async {
    await mount(tester);
    expect(crew, findsOneWidget);
    final up = crewTop(tester);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final halfway = crewTop(tester);
    expect(halfway, greaterThan(up));
    expect(finished, 0);
    await tester.tap(button, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 120));
    expect(finished, 1);
    // Fully down: below the strip, so clipped away.
    expect(crewTop(tester), greaterThan(halfway));
    await tester.pump(const Duration(milliseconds: 500));
    expect(finished, 1);
  });

  testWidgets('easeIn: slower at the start than at the end', (tester) async {
    await mount(tester);
    final up = crewTop(tester);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 110));
    final firstHalf = crewTop(tester) - up;
    await tester.pump(const Duration(milliseconds: 110));
    final secondHalf = crewTop(tester) - up - firstHalf;
    expect(secondHalf, greaterThan(firstHalf));
  });

  testWidgets('a failed call brings the crew back up', (tester) async {
    final reply = Completer<void>();
    onFinish = () {
      finished++;
      return reply.future;
    };
    await mount(tester);
    final up = crewTop(tester);
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));
    expect(finished, 1);
    expect(crewTop(tester), greaterThan(up));
    reply.complete();
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));
    expect(crewTop(tester), up);
    // And the button works again.
    onFinish = () => finished++;
    await tester.tap(button);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 230));
    expect(finished, 2);
  });

  testWidgets('reduced motion calls at once and nothing moves', (tester) async {
    await mount(tester, reduced: true);
    final up = crewTop(tester);
    await tester.tap(button);
    await tester.pump();
    expect(finished, 1);
    expect(crewTop(tester), up);
    await tester.pump(const Duration(milliseconds: 220));
    expect(crewTop(tester), up);
  });

  testWidgets('a disabled button does nothing', (tester) async {
    await mount(tester, disabled: true);
    expect(tester.widget<GameButton>(button).onPressed, isNull);
    await tester.tap(button, warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 300));
    expect(finished, 0);
  });

  testWidgets('time up calls at once, never delayed by the crew', (
    tester,
  ) async {
    await mount(tester, expired: true);
    await tester.pump();
    expect(timeUps, 1);
    expect(finished, 0);
    final up = crewTop(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(timeUps, 1);
    expect(crewTop(tester), up);
  });

  testWidgets('leaving while the crew ducks calls nothing', (tester) async {
    await mount(tester);
    await tester.tap(button);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    expect(finished, 0);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the crew is on a tall screen and gone on a short one', (
    tester,
  ) async {
    await mount(tester);
    expect(crew, findsOneWidget);
    await tester.binding.setSurfaceSize(const Size(320, 640));
    await tester.pump();
    expect(crew, findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final count in [4, 8]) {
    testWidgets('the phase strip is there and the crew stays, $count players', (
      tester,
    ) async {
      await mount(tester, count: count, size: const Size(360, 780));
      expect(find.byType(PhaseStrip), findsOneWidget);
      expect(tester.widget<PhaseStrip>(find.byType(PhaseStrip)).step, 2);
      expect(crew, findsOneWidget);
      // The strip is inside the header budget: it ends where the scene starts.
      expect(
        tester.getBottomLeft(find.byType(PhaseStrip)).dy,
        lessThanOrEqualTo(tester.getTopLeft(find.byType(TableScene)).dy + 0.5),
      );
      expect(tester.takeException(), isNull);
    });
  }

  for (final language in ['ar', 'en']) {
    for (final (size, scale) in [
      (const Size(320, 640), 1.0),
      (const Size(320, 640), 2.0),
      (const Size(360, 800), 1.0),
    ]) {
      for (final count in [4, 5, 10]) {
        testWidgets('fits $count long names, $size at $scale, $language', (
          tester,
        ) async {
          final handle = tester.ensureSemantics();
          await tester.binding.setSurfaceSize(size);
          await mount(
            tester,
            count: count,
            long: true,
            language: language,
            scale: scale,
            size: size,
          );
          expect(tester.takeException(), isNull);

          // The button stays whole and on screen, scrolled or not.
          final box = tester.getRect(button);
          expect(box.bottom, lessThanOrEqualTo(size.height));
          expect(box.left, greaterThanOrEqualTo(0));
          expect(box.right, lessThanOrEqualTo(size.width));
          final before = box.top;
          await tester.drag(
            find.byType(SingleChildScrollView),
            const Offset(0, -2000),
          );
          await tester.pump();
          expect(tester.getRect(button).top, before);
          expect(tester.takeException(), isNull);

          // One node per player, with the whole name.
          final names = _players(
            count,
            long: true,
            arabic: language == 'ar',
          ).map((p) => p.username);
          for (final name in names) {
            expect(find.bySemanticsLabel(name), findsOneWidget);
          }
          handle.dispose();
        });
      }
    }
  }

  testWidgets('reading order follows the direction', (tester) async {
    for (final (language, rightFirst) in [('ar', true), ('en', false)]) {
      await mount(tester, count: 5, language: language);
      final first = tester.getCenter(find.text('P1'));
      final second = tester.getCenter(find.text('P2'));
      final last = tester.getCenter(find.text('P5'));
      expect(first.dx > second.dx, rightFirst);
      expect(first.dx > last.dx, rightFirst);
    }
  });

  testWidgets('a long name shrinks, then ends in an ellipsis', (tester) async {
    await mount(tester, count: 10, long: true);
    final text = tester.widget<Text>(find.text('$_longName 1'));
    expect(text.overflow, TextOverflow.ellipsis);
    expect(text.maxLines, 1);
    final short = tester.getSize(find.text('$_longName 1'));
    final card = tester.getSize(
      find
          .ancestor(
            of: find.text('$_longName 1'),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(short.width, lessThanOrEqualTo(card.width));
  });

  const drawn = {
    'ar': [
      'كريم',
      'شوقي',
      'علي',
      'سارة',
      'حسن',
      'مازن',
      'يوسف',
      'نور',
      'ليلى',
      'عمر',
    ],
    'en': [
      'Kareem',
      'Shawky',
      'Ali',
      'Sara',
      'Hassan',
      'Mazen',
      'Youssef',
      'Nour',
      'Laila',
      'Omar',
    ],
  };
  bool cut(WidgetTester tester, String name) =>
      tester.renderObject<RenderParagraph>(find.text(name)).didExceedMaxLines;

  for (final language in ['ar', 'en']) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('short names are never cut, 320x640 at $scale, $language', (
        tester,
      ) async {
        await mount(
          tester,
          count: 10,
          language: language,
          scale: scale,
          names: drawn[language],
          size: const Size(320, 640),
        );
        for (final name in drawn[language]!) {
          expect(cut(tester, name), isFalse, reason: name);
        }
      });
    }
  }

  testWidgets('the cut probe sees a 20 character name', (tester) async {
    await mount(tester, count: 10, long: true, size: const Size(320, 640));
    expect(cut(tester, '$_longName 1'), isTrue);
  });
}
