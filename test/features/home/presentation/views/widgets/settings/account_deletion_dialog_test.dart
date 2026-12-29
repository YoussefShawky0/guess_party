import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/account_deletion_dialog.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

void main() {
  late Completer<Either<Failure, void>> answer;
  late GoRouter router;

  Future<void> openAndConfirm(WidgetTester tester) async {
    answer = Completer<Either<Failure, void>>();
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const Scaffold(body: Text('home page')),
          routes: [
            GoRoute(
              path: 'settings',
              builder: (context, _) => Scaffold(
                body: TextButton(
                  key: const Key('delete'),
                  onPressed: () => confirmAccountDeletion(
                    context: context,
                    deleteAccount: () => answer.future,
                  ),
                  child: const Text('settings page'),
                ),
              ),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        theme: AppTheme.lightTheme,
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    unawaited(router.push('/settings'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('delete')));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(FilledButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  testWidgets('Back does not close the progress dialog or Settings', (
    tester,
  ) async {
    await openAndConfirm(tester);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('settings page'), findsOneWidget);

    answer.complete(const Right(null));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('settings page'), findsOneWidget);
  });

  testWidgets('a failure closes only its own dialog and says why', (
    tester,
  ) async {
    await openAndConfirm(tester);

    answer.complete(const Left(ServerFailure('x', code: AppErrorCode.network)));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('settings page'), findsOneWidget);
    expect(find.byType(GameDialog), findsOneWidget);
  });

  testWidgets('a success closes the progress dialog and keeps the page', (
    tester,
  ) async {
    await openAndConfirm(tester);

    answer.complete(const Right(null));
    await tester.pumpAndSettle();

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.text('settings page'), findsOneWidget);
  });

  testWidgets('leaving while it runs does not touch a gone context', (
    tester,
  ) async {
    await openAndConfirm(tester);

    // Sign-out replaces the whole page while the call is still running.
    router.go('/');
    await tester.pump(const Duration(milliseconds: 400));
    answer.complete(const Right(null));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('home page'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
