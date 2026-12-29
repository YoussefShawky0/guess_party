import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/router/app_router.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/l10n/app_localizations.dart';

import '../../helpers/app_version_fakes.dart';
import '../../helpers/terms_fakes.dart';

void main() {
  testWidgets('the page-not-found screen never prints the location', (
    tester,
  ) async {
    final router = AppRouter.create(
      initialLocation: '/secret-marker-123',
      terms: FakeTermsService(TermsStatus.accepted),
      version: FakeAppVersionService(),
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Page Not Found'), findsOneWidget);
    expect(find.textContaining('secret-marker-123'), findsNothing);
  });
}
