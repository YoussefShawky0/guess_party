import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/rewards/domain/entities/rewards_snapshot.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/reward_celebration_sheet.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/rewards_fakes.dart';

RewardItem _reward(RewardId id) => RewardItem(
  id: id,
  owned: true,
  progress: 1,
  target: 1,
  earnedAt: rewardsNow,
  expiresAt: id == RewardId.a49
      ? rewardsNow.add(const Duration(days: 15))
      : null,
);

void main() {
  setUpAll(loadGameFonts);

  // The sheet is opened the way Home opens it, so it gets the height a real
  // bottom sheet gets.
  for (final locale in const [Locale('ar'), Locale('en')]) {
    for (final dark in [true, false]) {
      for (final size in const [
        Size(320, 568),
        Size(390, 844),
        Size(430, 932),
      ]) {
        for (final scale in [1.3, 2.0]) {
          for (final id in [RewardId.laurel, RewardId.moon, RewardId.a49]) {
            testWidgets('${locale.languageCode} ${dark ? 'dark' : 'light'} '
                '${size.width.toInt()}x${size.height.toInt()} x$scale '
                '${id.name}: scrolls, "later" is reachable', (tester) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);
              await tester.pumpWidget(
                RepositoryProvider<GameFeedback>.value(
                  value: SilentGameFeedback(),
                  child: MaterialApp(
                    theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                    locale: locale,
                    localizationsDelegates:
                        AppLocalizations.localizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    builder: (context, child) => MediaQuery(
                      data: MediaQuery.of(
                        context,
                      ).copyWith(textScaler: TextScaler.linear(scale)),
                      child: child!,
                    ),
                    home: Builder(
                      builder: (context) => Scaffold(
                        body: Center(
                          child: TextButton(
                            onPressed: () => showRewardCelebration(
                              context,
                              reward: _reward(id),
                              name: 'Sam',
                              avatarId: 'a07',
                            ),
                            child: const Text('open'),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              await tester.tap(find.text('open'));
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);

              final use = find.byKey(const Key('reward-celebration-use'));
              final later = find.byKey(const Key('reward-celebration-later'));
              for (final button in [use, later]) {
                await tester.ensureVisible(button);
                await tester.pump();
                expect(tester.takeException(), isNull);
                final box = tester.getRect(button);
                expect(box.left, greaterThanOrEqualTo(0));
                expect(box.right, lessThanOrEqualTo(size.width));
                expect(box.bottom, lessThanOrEqualTo(size.height));
                expect(box.height, greaterThanOrEqualTo(40));
                expect(button.hitTestable(), findsOneWidget);
              }
              await tester.tap(later);
              await tester.pumpAndSettle();
              expect(use, findsNothing);
            });
          }
        }
      }
    }
  }
}
