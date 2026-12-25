import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/presentation/cubit/countdown_cubit.dart';
import 'package:guess_party/features/room/presentation/views/countdown_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../../helpers/game_ui_helpers.dart' show loadGameFonts;

class _StubCountdown extends Cubit<CountdownState> implements CountdownCubit {
  _StubCountdown(super.initial);

  int resolves = 0;

  void answer(CountdownState state) => emit(state);

  @override
  Future<void> resolveRound() async => resolves++;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<_StubCountdown> _pump(
  WidgetTester tester, {
  CountdownState initial = const CountdownCounting(),
  Locale locale = const Locale('en'),
}) async {
  final cubit = _StubCountdown(initial);
  addTearDown(cubit.close);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => BlocProvider<CountdownCubit>.value(
          value: cubit,
          child: const CountdownScreen(roomId: 'r1'),
        ),
      ),
      GoRoute(
        path: AppRoutes.roomRoleRevealTemplate,
        builder: (_, _) => const Scaffold(body: Text('reveal')),
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (_, _) => const Scaffold(body: Text('home')),
      ),
    ],
  );
  await tester.pumpWidget(
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp.router(
        routerConfig: router,
        theme: AppTheme.darkTheme,
        locale: locale,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  return cubit;
}

void main() {
  setUpAll(loadGameFonts);

  testWidgets('counts 3, 2, then GO in the game font', (tester) async {
    await _pump(tester);
    expect(find.text('3'), findsOneWidget);
    expect(tester.widget<Text>(find.text('3')).style!.fontFamily, isNotNull);

    await tester.pump(const Duration(seconds: 1));
    expect(find.text('2'), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('GO!'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an unavailable round offers Retry and Go Back', (tester) async {
    final cubit = await _pump(
      tester,
      initial: const CountdownRoundUnavailable(AppErrorCode.network),
    );
    expect(find.byType(GameButton), findsOneWidget);

    await tester.tap(find.byType(GameButton));
    expect(cubit.resolves, 1);

    await tester.tap(find.text('Go Back'));
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
  });
}
