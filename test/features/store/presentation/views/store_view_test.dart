import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/store/presentation/cubit/store_cubit.dart';
import 'package:guess_party/features/store/presentation/views/store_view.dart';
import 'package:guess_party/shared/design/small_game_button.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../fake_store_service.dart';

final _en = AppLocalizationsEn();
final _ar = AppLocalizationsAr();

Future<StoreCubit> _pump(
  WidgetTester tester,
  FakeStoreService service, {
  Locale locale = const Locale('en'),
  double textScale = 1,
  // Tall by default: a ListView only builds what is on screen.
  Size size = const Size(400, 2600),
  Future<void> Function()? onReset,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final cubit = StoreCubit(
    service: service,
    analytics: const NoopAnalyticsService(),
  );
  addTearDown(cubit.close);
  await tester.pumpWidget(
    gameTestApp(
      locale: locale,
      textScale: textScale,
      disableAnimations: true,
      home: BlocProvider.value(
        value: cubit,
        child: StoreView(onReset: onReset),
      ),
    ),
  );
  await tester.pump();
  return cubit;
}

/// The cubit republishes service changes on a microtask: one pump to deliver,
/// one to draw.
Future<void> _settle(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
}

/// Lets the open snack bar time out and slide away.
Future<void> _snackGone(WidgetTester tester) async {
  // First the slide-in ends (that starts the 4 s timer), then the timer runs.
  await tester.pump(const Duration(seconds: 1));
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

Finder _card(StoreProduct p) => find.byKey(Key('store-card-${p.id}'));
Finder _buy(StoreProduct p) => find.byKey(Key('store-buy-${p.id}'));

void main() {
  setUpAll(loadGameFonts);

  group('partyPassSavingPercent', () {
    test('rounds down and compares in minor units', () {
      expect(partyPassSavingPercent(allOffers()), 23);
      // 3 x 19.99 = 59.97; pass 44.99: (5998 * 100 / 5997...) stays whole.
      final offers = {
        StoreProduct.partyPass: offerOf(StoreProduct.partyPass, 44.99),
        StoreProduct.removeAds: offerOf(StoreProduct.removeAds, 19.99),
        StoreProduct.avatarPack01: offerOf(StoreProduct.avatarPack01, 19.99),
        StoreProduct.avatarPack02: offerOf(StoreProduct.avatarPack02, 19.99),
      };
      expect(partyPassSavingPercent(offers), 24);
    });

    test('exactly 5 counts, just under 5 does not', () {
      Map<StoreProduct, StoreOffer> with_(double pass) => {
        StoreProduct.partyPass: offerOf(StoreProduct.partyPass, pass),
        StoreProduct.removeAds: offerOf(StoreProduct.removeAds, 10),
        StoreProduct.avatarPack01: offerOf(StoreProduct.avatarPack01, 10),
        StoreProduct.avatarPack02: offerOf(StoreProduct.avatarPack02, 0.01),
      };
      // sum 20.01: pass 19.00 saves 5.04%, pass 19.01 saves 4.99%.
      expect(partyPassSavingPercent(with_(19)), 5);
      expect(partyPassSavingPercent(with_(19.01)), isNull);
    });

    test('nothing when currencies differ, a part is missing or no gain', () {
      final mixed = allOffers()
        ..[StoreProduct.avatarPack02] = offerOf(
          StoreProduct.avatarPack02,
          49.99,
          currency: 'USD',
        );
      expect(partyPassSavingPercent(mixed), isNull);
      final missing = allOffers()..remove(StoreProduct.removeAds);
      expect(partyPassSavingPercent(missing), isNull);
      final pricey = allOffers()
        ..[StoreProduct.partyPass] = offerOf(StoreProduct.partyPass, 200);
      expect(partyPassSavingPercent(pricey), isNull);
      final free = {
        for (final p in StoreProduct.values) p: offerOf(p, 0, price: 'Test'),
      };
      expect(partyPassSavingPercent(free), isNull);
    });
  });

  group('states', () {
    testWidgets('loading', (tester) async {
      await _pump(tester, FakeStoreService());
      expect(find.byKey(const Key('store-loading')), findsOneWidget);
    });

    testWidgets('unavailable offers Try again, which restores', (tester) async {
      final service = FakeStoreService(
        const StoreSnapshot(
          availability: StoreAvailability.unavailable,
          ownership: OwnershipStatus.cached,
        ),
      )..restoreResult = false;
      await _pump(tester, service);

      expect(find.text(_en.storeUnavailable), findsOneWidget);
      await tester.tap(find.byKey(const Key('store-try-again')));
      await tester.pump();
      await tester.pump();

      expect(service.restoreCalls, 1);
      expect(find.text(_en.storeRestoreUnreachable), findsOneWidget);
    });

    testWidgets('available but nothing to sell is the unavailable state', (
      tester,
    ) async {
      await _pump(tester, FakeStoreService(availableSnapshot(offers: {})));
      expect(find.byKey(const Key('store-unavailable')), findsOneWidget);
    });

    testWidgets(
      'a down store with owned things never says everything is owned',
      (tester) async {
        await _pump(
          tester,
          FakeStoreService(
            const StoreSnapshot(
              availability: StoreAvailability.unavailable,
              ownership: OwnershipStatus.cached,
              owned: {StoreProduct.avatarPack01},
            ),
          ),
        );
        expect(
          find.byKey(Key('store-owned-${StoreProduct.avatarPack01.id}')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('store-all-owned')), findsNothing);
        expect(find.byKey(const Key('store-unavailable-note')), findsOneWidget);
        expect(find.byKey(const Key('store-try-again')), findsOneWidget);
      },
    );

    testWidgets('a loading store with owned things never says everything is '
        'owned', (tester) async {
      await _pump(
        tester,
        FakeStoreService(
          const StoreSnapshot(owned: {StoreProduct.avatarPack01}),
        ),
      );
      expect(find.byKey(const Key('store-all-owned')), findsNothing);
      expect(find.byKey(const Key('store-loading-more')), findsOneWidget);
    });

    testWidgets('Party Pass first, then the rest, each with its price', (
      tester,
    ) async {
      await _pump(tester, FakeStoreService(availableSnapshot()));

      final tops = [
        for (final p in [
          StoreProduct.partyPass,
          StoreProduct.removeAds,
          StoreProduct.avatarPack01,
          StoreProduct.avatarPack02,
        ])
          tester.getTopLeft(_card(p)).dy,
      ];
      expect(tops, [...tops]..sort());
      for (final raw in ['EGP 99.99', 'EGP 29.99', 'EGP 49.99']) {
        expect(find.text(raw), findsWidgets);
      }
      expect(find.text(_en.storePassLine(24)), findsOneWidget);
      expect(find.text(_en.storeSaving(23)), findsOneWidget);
    });

    testWidgets('the pass shows five real avatars, a pack shows its face', (
      tester,
    ) async {
      await _pump(tester, FakeStoreService(availableSnapshot()));

      final pass = tester.widgetList<PlayerAvatar>(
        find.descendant(
          of: find.byKey(Key('store-avatars-${StoreProduct.partyPass.id}')),
          matching: find.byType(PlayerAvatar),
        ),
      );
      expect(pass, hasLength(5));
      expect(pass.every((a) => AvatarCatalog.isValid(a.avatarId)), isTrue);

      PlayerAvatar face(StoreProduct p) =>
          tester.widget<PlayerAvatar>(find.byKey(Key('store-avatars-${p.id}')));
      expect(
        face(StoreProduct.avatarPack01).avatarId,
        AvatarCatalog.disguiseIds.first,
      );
      expect(
        face(StoreProduct.avatarPack02).avatarId,
        AvatarCatalog.animalIds.first,
      );
      // Remove ads has no picture.
      expect(
        find.byKey(Key('store-avatars-${StoreProduct.removeAds.id}')),
        findsNothing,
      );
    });

    testWidgets('the pass is the gold button, the rows are secondary', (
      tester,
    ) async {
      await _pump(tester, FakeStoreService(availableSnapshot()));
      expect(
        tester.widget<GameButton>(_buy(StoreProduct.partyPass)).variant,
        GameButtonVariant.reward,
      );
      for (final p in [StoreProduct.removeAds, StoreProduct.avatarPack01]) {
        expect(tester.widget<SmallGameButton>(_buy(p)), isNotNull);
      }
    });
    testWidgets('no saving line for different currencies', (tester) async {
      final offers = allOffers()
        ..[StoreProduct.removeAds] = offerOf(
          StoreProduct.removeAds,
          29.99,
          currency: 'USD',
        );
      await _pump(tester, FakeStoreService(availableSnapshot(offers: offers)));
      expect(find.textContaining('Saves'), findsNothing);
    });

    testWidgets('a product neither on offer, owned nor pending is hidden', (
      tester,
    ) async {
      final offers = {
        StoreProduct.removeAds: offerOf(StoreProduct.removeAds, 29.99),
      };
      await _pump(tester, FakeStoreService(availableSnapshot(offers: offers)));
      expect(_card(StoreProduct.removeAds), findsOneWidget);
      expect(_card(StoreProduct.partyPass), findsNothing);
      expect(_card(StoreProduct.avatarPack01), findsNothing);
      expect(_card(StoreProduct.avatarPack02), findsNothing);
    });

    testWidgets('owned shows Owned, with no price button', (tester) async {
      final offers = allOffers()..remove(StoreProduct.partyPass);
      await _pump(
        tester,
        FakeStoreService(
          availableSnapshot(
            offers: offers..remove(StoreProduct.removeAds),
            owned: {StoreProduct.removeAds},
          ),
        ),
      );
      expect(
        find.byKey(Key('store-owned-${StoreProduct.removeAds.id}')),
        findsOneWidget,
      );
      expect(_buy(StoreProduct.removeAds), findsNothing);
      expect(_buy(StoreProduct.avatarPack01), findsOneWidget);
      expect(find.byKey(const Key('store-all-owned')), findsNothing);
    });

    testWidgets('pending explains itself and offers no button', (tester) async {
      final offers = allOffers()
        ..remove(StoreProduct.partyPass)
        ..remove(StoreProduct.avatarPack01);
      await _pump(
        tester,
        FakeStoreService(
          availableSnapshot(
            offers: offers,
            pending: {StoreProduct.avatarPack01},
          ),
        ),
      );
      expect(find.text(_en.storePending), findsOneWidget);
      expect(find.text(_en.storePendingBody), findsOneWidget);
      expect(_buy(StoreProduct.avatarPack01), findsNothing);
    });

    testWidgets('while buying: spinner there, other buttons off', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeStoreService(availableSnapshot(buying: StoreProduct.avatarPack01)),
      );
      expect(
        tester
            .widget<SmallGameButton>(_buy(StoreProduct.avatarPack01))
            .isLoading,
        isTrue,
      );
      expect(
        tester
            .widget<SmallGameButton>(_buy(StoreProduct.removeAds))
            .onPressed,
        isNull,
      );
      expect(
        tester.widget<GameButton>(_buy(StoreProduct.partyPass)).onPressed,
        isNull,
      );
    });

    testWidgets('everything owned says so, and rows read Owned', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeStoreService(
          availableSnapshot(offers: {}, owned: {StoreProduct.partyPass}),
        ),
      );
      expect(find.byKey(const Key('store-all-owned')), findsOneWidget);
      expect(find.text(_en.storeOwned), findsNWidgets(4));
    });

    testWidgets('tapping a price starts that checkout', (tester) async {
      final service = FakeStoreService(availableSnapshot());
      await _pump(tester, service);
      await tester.ensureVisible(_buy(StoreProduct.avatarPack02));
      await tester.tap(_buy(StoreProduct.avatarPack02));
      await tester.pump();
      expect(service.bought, [StoreProduct.avatarPack02]);
    });

    testWidgets('the screen follows the service', (tester) async {
      final service = FakeStoreService(availableSnapshot());
      await _pump(tester, service);
      service.emit(
        availableSnapshot(
          offers: allOffers()..remove(StoreProduct.partyPass),
          owned: {StoreProduct.removeAds},
        ),
      );
      await _settle(tester);
      expect(_card(StoreProduct.partyPass), findsNothing);
      expect(
        find.byKey(Key('store-owned-${StoreProduct.removeAds.id}')),
        findsOneWidget,
      );
    });
  });

  group('test store', () {
    testWidgets('banner, and reset only when the service can', (tester) async {
      var resets = 0;
      await _pump(
        tester,
        FakeStoreService(availableSnapshot(isTestStore: true)),
        onReset: () async => resets++,
      );
      expect(find.text(_en.storeTestBanner), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('store-reset')),
        200,
      );
      await tester.tap(find.byKey(const Key('store-reset')));
      await tester.pump();
      expect(resets, 1);
    });

    testWidgets('no reset without onReset, no banner in a real store', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeStoreService(availableSnapshot(isTestStore: true)),
      );
      expect(find.text(_en.storeTestBanner), findsOneWidget);
      expect(find.byKey(const Key('store-reset')), findsNothing);

      await _pump(tester, FakeStoreService(availableSnapshot()));
      expect(find.text(_en.storeTestBanner), findsNothing);
    });
  });

  group('feedback', () {
    testWidgets('purchased, pending and failed speak; cancelled is silent', (
      tester,
    ) async {
      final service = FakeStoreService(availableSnapshot());
      await _pump(tester, service);

      service.emitOutcome(StoreProduct.removeAds, StoreOutcomeKind.cancelled);
      await _settle(tester);
      expect(find.byType(SnackBar), findsNothing);

      service.emitOutcome(StoreProduct.removeAds, StoreOutcomeKind.purchased);
      await _settle(tester);
      expect(find.text(_en.storePurchased), findsOneWidget);

      service.emitOutcome(StoreProduct.removeAds, StoreOutcomeKind.pending);
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(_en.storePurchasePending), findsOneWidget);

      service.emitOutcome(StoreProduct.removeAds, StoreOutcomeKind.failed);
      await _settle(tester);
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text(_en.storePurchaseFailed), findsOneWidget);
    });

    testWidgets('one message per outcome, not one per rebuild', (tester) async {
      final service = FakeStoreService(availableSnapshot());
      await _pump(tester, service);
      service.emitOutcome(StoreProduct.removeAds, StoreOutcomeKind.purchased);
      await _settle(tester);
      // Unrelated changes rebuild the screen; the old outcome stays in state.
      service.emit(availableSnapshot(owned: {StoreProduct.removeAds}));
      await _settle(tester);
      await _snackGone(tester);
      expect(find.byType(SnackBar), findsNothing);

      // The same outcome again is a new one.
      service.emitOutcome(StoreProduct.removeAds, StoreOutcomeKind.purchased);
      await _settle(tester);
      expect(find.text(_en.storePurchased), findsOneWidget);
    });

    testWidgets('restore: found, nothing found, could not reach', (
      tester,
    ) async {
      final service = FakeStoreService(availableSnapshot());
      await _pump(tester, service);
      final restore = find.byKey(const Key('store-restore'));
      await tester.scrollUntilVisible(restore, 200);

      service.restoreResult = true;
      await tester.tap(restore);
      await _settle(tester);
      expect(find.text(_en.storeRestoreNothing), findsOneWidget);

      service.snapshotOnRestore = availableSnapshot(
        owned: {StoreProduct.avatarPack01},
      );
      await _snackGone(tester);
      await tester.scrollUntilVisible(restore, 200);
      await tester.tap(restore);
      await _settle(tester);
      expect(find.text(_en.storeRestoreFound), findsOneWidget);

      service.restoreResult = false;
      await _snackGone(tester);
      await tester.scrollUntilVisible(restore, 200);
      await tester.tap(restore);
      await _settle(tester);
      expect(find.text(_en.storeRestoreUnreachable), findsOneWidget);
      expect(service.restoreCalls, 3);
    });
  });

  group('Arabic', () {
    testWidgets('prices stay left to right and equal the store text', (
      tester,
    ) async {
      await _pump(
        tester,
        FakeStoreService(availableSnapshot()),
        locale: const Locale('ar'),
      );
      final price = find.text('EGP 99.99');
      expect(price, findsOneWidget);
      expect(
        Directionality.of(tester.element(price)),
        TextDirection.ltr,
        reason: 'a Latin price must not be reversed inside Arabic text',
      );
      expect(find.text(_ar.storePassLine(24)), findsOneWidget);
      expect(find.text(_ar.storeSaving(23)), findsOneWidget);
    });

    testWidgets('a price written in Arabic keeps the inherited direction', (
      tester,
    ) async {
      final offers = allOffers()
        ..[StoreProduct.removeAds] = offerOf(
          StoreProduct.removeAds,
          29.99,
          price: '٢٩٫٩٩ ج.م.',
        );
      await _pump(
        tester,
        FakeStoreService(availableSnapshot(offers: offers)),
        locale: const Locale('ar'),
      );
      expect(
        Directionality.of(tester.element(find.text('٢٩٫٩٩ ج.م.'))),
        TextDirection.rtl,
      );
    });
  });

  // Every state, both languages, the smallest phone with large text and a
  // normal one: nothing may overflow.
  final states = <String, StoreSnapshot Function()>{
    'loading': () => const StoreSnapshot(),
    'unavailable': () => const StoreSnapshot(
      availability: StoreAvailability.unavailable,
      ownership: OwnershipStatus.cached,
    ),
    'all offers': () => availableSnapshot(isTestStore: true),
    'buying': () => availableSnapshot(buying: StoreProduct.partyPass),
    'pending and owned': () => availableSnapshot(
      offers: {StoreProduct.removeAds: offerOf(StoreProduct.removeAds, 29.99)},
      owned: {StoreProduct.avatarPack01},
      pending: {StoreProduct.avatarPack02},
    ),
    'down with cached owned': () => const StoreSnapshot(
      availability: StoreAvailability.unavailable,
      ownership: OwnershipStatus.cached,
      owned: {StoreProduct.avatarPack01},
    ),
    'loading with cached owned': () =>
        const StoreSnapshot(owned: {StoreProduct.avatarPack01}),
    'everything owned': () =>
        availableSnapshot(offers: {}, owned: {StoreProduct.partyPass}),
  };
  for (final locale in ['en', 'ar']) {
    for (final (size, scale) in [
      (const Size(320, 640), 1.3),
      (const Size(360, 640), 1.0),
    ]) {
      for (final entry in states.entries) {
        testWidgets(
          'no overflow: ${entry.key} / $locale / ${size.width.toInt()}x'
          '${size.height.toInt()} @$scale',
          (tester) async {
            await _pump(
              tester,
              FakeStoreService(entry.value()),
              locale: Locale(locale),
              size: size,
              textScale: scale,
              onReset: () async {},
            );
            expect(tester.takeException(), isNull);
            // The bottom of the list too.
            final list = find.byType(Scrollable);
            if (list.evaluate().isNotEmpty) {
              await tester.drag(list.first, const Offset(0, -2000));
              await tester.pump();
            }
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
