import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/presentation/views/widgets/guest_banner.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import '../../../../helpers/game_ui_helpers.dart';

void main() {
  testWidgets('tells Home when the player returns from the secure page', (
    tester,
  ) async {
    var returned = 0;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: GuestBanner(
              userId: 'u1',
              store: FakeBadgeSummaryStore(),
              onReturned: () => returned++,
            ),
          ),
        ),
        GoRoute(
          path: AppRoutes.accountUpgrade,
          builder: (_, _) => const Scaffold(body: Text('upgrade-page')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('home-guest-banner-open')));
    await tester.pumpAndSettle();
    expect(find.text('upgrade-page'), findsOneWidget);
    expect(returned, 0);

    router.pop();
    await tester.pumpAndSettle();
    expect(returned, 1);
  });
}
