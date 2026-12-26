import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/game/presentation/round/phase_strip.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/online_round_helpers.dart';

Widget _strip(int step, {String locale = 'en', double scale = 1}) =>
    onlineRoundApp(
      locale: Locale(locale),
      textScale: scale,
      child: Center(
        child: ColoredBox(
          color: AppColors.stageVote,
          child: PhaseStrip(step: step),
        ),
      ),
    );

void main() {
  setUpAll(loadGameFonts);

  testWidgets('done steps are ticked, now is gold, later is dim', (
    tester,
  ) async {
    await tester.pumpWidget(_strip(3));
    expect(find.byIcon(Icons.check), findsNWidgets(2));
    // The number of the current and the later step stay as numbers.
    expect(find.text('3'), findsOneWidget);
    expect(find.text('4'), findsOneWidget);
    expect(find.text('1'), findsNothing);
    final gold = tester.widgetList<Container>(find.byType(Container)).where((
      c,
    ) {
      final d = c.decoration;
      return d is BoxDecoration && d.color == AppColors.rewardGold;
    });
    expect(gold, hasLength(1));
  });

  testWidgets('one screen-reader label for the whole strip', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(_strip(3));
    expect(find.bySemanticsLabel('Step 3 of 4: Vote'), findsOneWidget);
    expect(find.bySemanticsLabel('Vote'), findsNothing);
    await tester.pumpWidget(_strip(4, locale: 'ar'));
    expect(find.bySemanticsLabel('الخطوة 4 من 4: النتيجة'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('in Arabic the strip runs right to left', (tester) async {
    await tester.pumpWidget(_strip(3, locale: 'ar'));
    expect(
      tester.getCenter(find.text('الكلمة')).dx,
      greaterThan(tester.getCenter(find.text('النتيجة')).dx),
    );
    await tester.pumpWidget(_strip(3));
    expect(
      tester.getCenter(find.text('Word')).dx,
      lessThan(tester.getCenter(find.text('Result')).dx),
    );
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('fits 320x568 at text scale 2.0 in $locale', (tester) async {
      useScreen(tester, const Size(320, 568));
      for (final step in [1, 2, 3, 4]) {
        await tester.pumpWidget(_strip(step, locale: locale, scale: 2));
        expect(tester.takeException(), isNull);
        expect(
          tester.getRect(find.byType(PhaseStrip)).width,
          lessThanOrEqualTo(320),
        );
      }
    });
  }
}
