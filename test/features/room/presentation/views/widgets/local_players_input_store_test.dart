import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/presentation/views/widgets/local_players_input.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

import '../../../../store/fake_avatar_trial_service.dart';
import '../../../../store/fake_store_service.dart';

class _Reports {
  final names = <List<String>>[];
  final avatars = <List<String>>[];
}

Future<_Reports> _pump(
  WidgetTester tester,
  StoreService store, {
  List<Object?>? pushed,
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 3000),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final reports = _Reports();
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
          body: SingleChildScrollView(
            child: LocalPlayersInput(
              maxPlayers: 4,
              storeService: store,
              onPlayersChanged: reports.names.add,
              onAvatarsChanged: reports.avatars.add,
            ),
          ),
        ),
      ),
      GoRoute(
        path: AppRoutes.store,
        builder: (context, state) {
          pushed?.add(state.extra);
          return Scaffold(
            body: TextButton(
              onPressed: context.pop,
              child: const Text('back from store'),
            ),
          );
        },
      ),
    ],
  );
  addTearDown(router.dispose);
  await tester.pumpWidget(
    MaterialApp.router(
      routerConfig: router,
      theme: AppTheme.darkTheme,
      locale: locale,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
    ),
  );
  await tester.pumpAndSettle();
  return reports;
}

Future<void> _pickFor(WidgetTester tester, int seat, String id) async {
  await tester.tap(find.byKey(Key('local-avatar-$seat')));
  await tester.pumpAndSettle();
  final option = find.byKey(Key('avatar-option-$id'));
  await tester.scrollUntilVisible(
    option,
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.ensureVisible(option);
  await tester.pump();
  await tester.tap(option);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('defaults stay free, whatever the phone owns', (tester) async {
    final reports = await _pump(
      tester,
      FakeStoreService(availableSnapshot(owned: {StoreProduct.partyPass})),
    );
    final fields = find.byType(TextField);
    for (var i = 0; i < 4; i++) {
      await tester.enterText(fields.at(i), 'P$i');
    }
    await tester.pump();

    final ids = reports.avatars.last;
    expect(ids, hasLength(4));
    expect(ids.every(AvatarCatalog.isFree), isTrue);
    expect(ids.toSet(), hasLength(4));
  });

  testWidgets('a pack bought on the phone works for every seat', (
    tester,
  ) async {
    final reports = await _pump(
      tester,
      FakeStoreService(availableSnapshot(owned: {StoreProduct.avatarPack02})),
    );
    final fields = find.byType(TextField);
    for (var i = 0; i < 4; i++) {
      await tester.enterText(fields.at(i), 'P$i');
    }
    await _pickFor(tester, 1, 'a40');
    await _pickFor(tester, 3, 'a41');

    final ids = reports.avatars.last;
    expect(ids[1], 'a40');
    expect(ids[3], 'a41');
    expect(AvatarCatalog.isFree(ids[0]), isTrue);
    expect(AvatarCatalog.isFree(ids[2]), isTrue);
  });

  testWidgets('without a store only free avatars are offered', (tester) async {
    await _pump(tester, const DisabledStoreService());
    await tester.tap(find.byKey(const Key('local-avatar-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('avatar-option-a24')), findsOneWidget);
    expect(find.byKey(const Key('avatar-option-a25')), findsNothing);
    expect(find.byKey(const Key('avatar-lock-badge')), findsNothing);
  });

  testWidgets('a locked avatar opens the store and the names are still here', (
    tester,
  ) async {
    final pushed = <Object?>[];
    final reports = await _pump(
      tester,
      FakeStoreService(availableSnapshot()),
      pushed: pushed,
    );
    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Ann');
    await tester.enterText(fields.at(1), 'Bob');
    await tester.pump();
    final before = List<String>.of(reports.avatars.last);

    await _pickFor(tester, 0, 'a25');
    // The sheet comes first; "See the store" goes on.
    expect(find.byKey(const Key('locked-avatar-large')), findsOneWidget);
    await tester.tap(find.byKey(const Key('locked-see-store')));
    await tester.pumpAndSettle();
    expect(find.text('back from store'), findsOneWidget);
    expect(pushed, [StoreSource.avatarPicker]);

    await tester.tap(find.text('back from store'));
    await tester.pumpAndSettle();

    // push, not go: the very same form comes back with what was typed.
    expect(find.text('Ann'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    expect(reports.names.last, ['Ann', 'Bob']);
    expect(reports.avatars.last, before, reason: 'no avatar changed');
  });

  group('locked avatar sheet on a seat', () {
    testWidgets('buying the pack gives that seat the avatar', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final reports = await _pump(tester, store);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Ann');
      await tester.enterText(fields.at(1), 'Bob');
      await tester.pump();

      await _pickFor(tester, 1, 'a25');
      await tester.tap(find.byKey(const Key('store-buy-avatar_pack_01')));
      await tester.pump();
      expect(store.bought, [StoreProduct.avatarPack01]);

      store.emit(availableSnapshot(owned: {StoreProduct.avatarPack01}));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('locked-avatar-large')), findsNothing);
      expect(reports.avatars.last[1], 'a25');
      expect(reports.avatars.last[0], isNot('a25'));
    });

    testWidgets('never offers an ad or a trial, whatever the service says', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(
        initial: AvatarTrialSnapshot(
          ready: true,
          active: AvatarTrial(
            avatarId: 'a25',
            expiresAt: DateTime.now().toUtc().add(const Duration(hours: 5)),
          ),
          tried: const {'a25'},
        ),
        offerable: {'a26'},
      );
      sl.registerSingleton<AvatarTrialService>(trial);
      addTearDown(() => sl.unregister<AvatarTrialService>());

      await _pump(tester, FakeStoreService(availableSnapshot()));
      await tester.tap(find.byKey(const Key('local-avatar-0')));
      await tester.pumpAndSettle();
      final active = find.byKey(const Key('avatar-option-a25'));
      await tester.scrollUntilVisible(
        active,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      // Locked, no "24h": a running trial is not usable at a table.
      expect(find.byKey(const Key('avatar-trial-badge')), findsNothing);
      expect(
        find.descendant(
          of: active,
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsOneWidget,
      );
      await tester.ensureVisible(active);
      await tester.pump();
      await tester.tap(active);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('locked-avatar-large')), findsOneWidget);
      expect(find.byKey(const Key('locked-watch-ad')), findsNothing);
      expect(trial.asked, isEmpty);
      expect(trial.watched, isEmpty);
    });
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('no overflow at 320x640 text 1.3 with the picker ($locale)', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        locale: Locale(locale),
        textScale: 1.3,
        size: const Size(320, 640),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('local-avatar-0')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
