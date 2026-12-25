import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/views/widgets/profile/profile_stage.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/blue_stage.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';

void main() {
  setUpAll(loadGameFonts);

  for (final (locale, rotation) in [
    (const Locale('ar'), math.pi / 9),
    (const Locale('en'), -math.pi / 9),
  ]) {
    testWidgets('Me stage keeps its gradient and geometry ($locale)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      tester.view.padding = const FakeViewPadding(top: 24);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          theme: AppTheme.lightTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileStage(
                userInfo: const UserInfo(
                  id: 'player',
                  username: 'Sam',
                  isAnonymous: false,
                  email: 'sam@example.com',
                  isLegacyAccount: false,
                ),
                friendCode: 'ABCD2345',
                onEditAvatar: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final stage = find.byType(BlueStage);
      final box =
          tester
                  .widget<DecoratedBox>(
                    find
                        .descendant(
                          of: stage,
                          matching: find.byType(DecoratedBox),
                        )
                        .first,
                  )
                  .decoration
              as BoxDecoration;
      expect(
        box.borderRadius,
        const BorderRadius.vertical(bottom: Radius.circular(34)),
      );
      final gradient = box.gradient! as LinearGradient;
      expect(gradient.begin, Alignment.topCenter);
      expect(gradient.end, Alignment.bottomCenter);
      expect((gradient.transform! as GradientRotation).radians, rotation);
      expect(gradient.stops, [0, .6, 1]);
      expect(gradient.colors, [
        AppColors.primaryLight,
        AppColors.stageTalk,
        AppColors.stageBlueDeep,
      ]);
      final status = tester.binding.renderViews.single.debugLayer!
          .find<SystemUiOverlayStyle>(const Offset(180, 12));
      expect(status?.statusBarIconBrightness, Brightness.light);
      final avatar = find.byKey(const Key('profile-avatar-edit'));
      expect(tester.getRect(avatar), const Rect.fromLTWH(126, 46, 108, 108));
      expect(tester.getSize(find.byType(PlayerAvatar)), const Size.square(100));
      expect(tester.getTopLeft(find.text('Sam')).dy, 158);
      final code = find.byKey(const Key('profile-friend-code'));
      expect(tester.getRect(stage).bottom, tester.getRect(code).bottom + 14);
    });
  }
}
