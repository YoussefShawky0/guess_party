import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/data/shared_prefs_room_setup_store.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/features/room/presentation/views/create_room_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'create_room_test_support.dart';

/// The form with the real name rules, the real "Surprise us" and the real
/// store: nothing here is replaced except the server.
Future<ScriptedCubit> _open(WidgetTester tester) async {
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = ScriptedCubit();
  addTearDown(cubit.close);
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => BlocProvider<RoomCubit>.value(
          value: cubit,
          child: CreateRoomView(
            username: 'Sam',
            roomQueryService: FakeQuery(),
            userId: 'u1',
            setupStore: SharedPrefsRoomSetupStore(),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.roomCountdownTemplate,
        builder: (_, _) => const Scaffold(body: Text('countdown')),
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    RepositoryProvider<GameFeedback>.value(
      value: SilentGameFeedback(),
      child: MaterialApp.router(
        key: UniqueKey(),
        routerConfig: router,
        theme: AppTheme.darkTheme,
        locale: const Locale('ar'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return cubit;
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a played group comes back with one tap, until it is forgotten', (
    tester,
  ) async {
    const names = ['أحمد', 'منى', 'سارة', 'كريم'];
    final first = await _open(tester);
    await goToRoster(tester);
    expect(find.byKey(const Key('saved-group-use')), findsNothing);
    await typeNames(tester, names);
    await tapPrimary(tester);
    await tester.pumpAndSettle();
    expect(first.created.single['names'], names);
    final played = first.created.single['category'];
    expect(serverCategories.keys, contains(played));

    // The app is opened again: the last mode, then the last group.
    final second = await _open(tester);
    await tapPrimary(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saved-group-use')));
    await tester.pump();
    await tapPrimary(tester);
    await tester.pumpAndSettle();
    expect(second.created.single['mode'], 'local');
    expect(second.created.single['names'], names);
    expect(second.created.single['avatars'], first.created.single['avatars']);
    // "Surprise us" does not repeat the category just played.
    expect(second.created.single['category'], isNot(played));

    // One test, not two: the store queues its writes in one static future,
    // which would stay tied to the fake clock of the first test.
    await _open(tester);
    await tapPrimary(tester);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('saved-group-forget')));
    await tester.pumpAndSettle();

    await _open(tester);
    await tapPrimary(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('roster-field-0')), findsOneWidget);
    expect(find.byKey(const Key('saved-group-use')), findsNothing);
  });

  testWidgets('the real rules refuse the same name twice', (tester) async {
    final cubit = await _open(tester);
    await goToRoster(tester);
    await typeNames(tester, ['Amy', 'amy ', 'Cat', 'Dan']);
    await tapPrimary(tester);
    expect(find.byKey(const Key('roster-error-1')), findsOneWidget);
    expect(cubit.created, isEmpty);
  });
}
