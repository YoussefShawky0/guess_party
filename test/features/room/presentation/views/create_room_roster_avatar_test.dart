import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/di/injection_container.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/analytics_service.dart'
    show StoreSource;
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/season/presentation/cubit/season_cubit.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

import '../../../../helpers/season_fakes.dart';

import '../../../store/fake_avatar_trial_service.dart';
import '../../../store/fake_store_service.dart';
import 'create_room_test_support.dart';

/// The Shared-Device seat avatars: what `LocalPlayersInput` used to cover,
/// now on the roster of step 2.

List<Object?> _pushed = [];

GoRoute _storeRoute() => GoRoute(
  path: AppRoutes.store,
  builder: (context, state) {
    _pushed.add(state.extra);
    return Scaffold(
      body: TextButton(
        onPressed: context.pop,
        child: const Text('back from store'),
      ),
    );
  },
);

Future<CreateRoomRig> _pump(
  WidgetTester tester,
  StoreService store, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(800, 3000),
  SeasonCubit? season,
}) async {
  _pushed = [];
  final rig = await pumpCreateRoom(
    tester,
    storeService: store,
    locale: locale,
    textScale: textScale,
    size: size,
    season: season,
    extraRoutes: [_storeRoute()],
  );
  await goToRoster(tester);
  return rig;
}

Future<void> _pickFor(WidgetTester tester, int seat, String id) async {
  await tester.ensureVisible(find.byKey(Key('local-avatar-$seat')));
  await tester.pump();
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

List<String> _sentAvatars(CreateRoomRig rig) =>
    List<String>.from(rig.cubit.created.last['avatars']! as List);

void main() {
  testWidgets('defaults stay free, whatever the phone owns', (tester) async {
    final rig = await _pump(
      tester,
      FakeStoreService(availableSnapshot(owned: {StoreProduct.partyPass})),
    );
    await typeNames(tester, ['P0', 'P1', 'P2', 'P3']);
    await tapPrimary(tester);

    final ids = _sentAvatars(rig);
    expect(ids, hasLength(4));
    expect(ids.every(AvatarCatalog.isFree), isTrue);
    expect(ids.toSet(), hasLength(4));
  });

  testWidgets('a pack bought on the phone works for every seat', (
    tester,
  ) async {
    final rig = await _pump(
      tester,
      FakeStoreService(availableSnapshot(owned: {StoreProduct.avatarPack02})),
    );
    await typeNames(tester, ['P0', 'P1', 'P2', 'P3']);
    await _pickFor(tester, 1, 'a40');
    await _pickFor(tester, 3, 'a41');
    await tapPrimary(tester);

    final ids = _sentAvatars(rig);
    expect(ids[1], 'a40');
    expect(ids[3], 'a41');
    expect(AvatarCatalog.isFree(ids[0]), isTrue);
    expect(AvatarCatalog.isFree(ids[2]), isTrue);
  });

  group('season avatars', () {
    Future<SeasonCubit> owning() async {
      final cubit = await loadedSeason(
        FakeSeasonRepository.answering(seasonSnapshot()),
      );
      addTearDown(cubit.close);
      return cubit;
    }

    testWidgets('the account\'s own seat may wear one it owns', (tester) async {
      final rig = await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        season: await owning(),
      );
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee']);
      await _pickFor(tester, 0, 'a50');
      await tapPrimary(tester);

      expect(_sentAvatars(rig).first, 'a50');
    });

    testWidgets('the seats of other people never see season avatars', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        season: await owning(),
      );
      await tester.tap(find.byKey(const Key('local-avatar-1')));
      await tester.pumpAndSettle();

      expect(find.text('Season characters'), findsNothing);
      expect(find.byKey(const Key('avatar-option-a50')), findsNothing);
    });

    testWidgets('the own seat lists only what is owned', (tester) async {
      await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        season: await owning(),
      );
      await tester.tap(find.byKey(const Key('local-avatar-0')));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.byKey(const Key('avatar-option-a50')),
        200,
        scrollable: find.byType(Scrollable).last,
      );

      expect(find.text('Season characters'), findsOneWidget);
      expect(find.byKey(const Key('avatar-option-a51')), findsNothing);
    });

    testWidgets('no season cubit: nothing season-like is offered', (
      tester,
    ) async {
      await _pump(tester, FakeStoreService(availableSnapshot()));
      await tester.tap(find.byKey(const Key('local-avatar-0')));
      await tester.pumpAndSettle();

      expect(find.text('Season characters'), findsNothing);
    });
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
    final rig = await _pump(tester, FakeStoreService(availableSnapshot()));
    await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee']);

    await _pickFor(tester, 0, 'a25');
    // The sheet comes first; "See the store" goes on.
    expect(find.byKey(const Key('locked-avatar-large')), findsOneWidget);
    await tester.tap(find.byKey(const Key('locked-see-store')));
    await tester.pumpAndSettle();
    expect(find.text('back from store'), findsOneWidget);
    expect(_pushed, [StoreSource.avatarPicker]);

    await tester.tap(find.text('back from store'));
    await tester.pumpAndSettle();

    // push, not go: the very same form comes back with what was typed.
    expect(find.text('Ann'), findsOneWidget);
    expect(find.text('Bob'), findsOneWidget);
    await tapPrimary(tester);
    expect(_sentAvatars(rig), [
      'a01',
      'a08',
      'a15',
      'a22',
    ], reason: 'no avatar changed');
  });

  group('locked avatar sheet on a seat', () {
    testWidgets('buying the pack gives that seat the avatar', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final rig = await _pump(tester, store);
      await typeNames(tester, ['Ann', 'Bob', 'Cy', 'Dee']);

      await _pickFor(tester, 1, 'a25');
      await tester.tap(find.byKey(const Key('store-buy-avatar_pack_01')));
      await tester.pump();
      expect(store.bought, [StoreProduct.avatarPack01]);

      store.emit(availableSnapshot(owned: {StoreProduct.avatarPack01}));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('locked-avatar-large')), findsNothing);
      await tapPrimary(tester);
      final ids = _sentAvatars(rig);
      expect(ids[1], 'a25');
      expect(ids[0], isNot('a25'));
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
