import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/analytics_service.dart';
import 'package:guess_party/core/services/avatar_trial_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/store/presentation/views/widgets/locked_avatar_sheet.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';

import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/recording_analytics.dart';
import '../../fake_avatar_trial_service.dart';
import '../../fake_store_service.dart';

final _en = AppLocalizationsEn();
final _ar = AppLocalizationsAr();

class _Opened {
  LockedAvatarOutcome? outcome;
  bool closed = false;
}

Future<_Opened> _open(
  WidgetTester tester,
  FakeStoreService store, {
  FakeAvatarTrialService? trial,
  RecordingAnalytics? analytics,
  String avatarId = 'a25',
  Locale locale = const Locale('en'),
  double textScale = 1,
  Size size = const Size(400, 900),
  bool dark = true,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final opened = _Opened();
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                opened.outcome = await showLockedAvatarSheet(
                  context,
                  avatarId: avatarId,
                  storeService: store,
                  analytics: analytics ?? const NoopAnalyticsService(),
                  trialService: trial,
                );
                opened.closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  return opened;
}

Finder _key(String key) => find.byKey(Key(key));
final _buy = find.byKey(const Key('store-buy-avatar_pack_01'));
final _watch = find.byKey(const Key('locked-watch-ad'));

AvatarTrialSnapshot _activeFor(String id, {Set<String> tried = const {}}) =>
    AvatarTrialSnapshot(
      ready: true,
      active: AvatarTrial(
        avatarId: id,
        expiresAt: DateTime.now().toUtc().add(const Duration(hours: 5)),
      ),
      tried: {...tried, id},
    );

void main() {
  setUpAll(loadGameFonts);

  group('content', () {
    testWidgets('shows the avatar large, its pack, all 12 and the price', (
      tester,
    ) async {
      await _open(tester, FakeStoreService(availableSnapshot()));

      expect(_key('locked-avatar-large'), findsOneWidget);
      expect(tester.getSize(_key('locked-avatar-large')).width, 112);
      expect(find.text(_en.storeDisguisesTitle), findsOneWidget);
      expect(find.text(_en.storeDisguisesBody), findsOneWidget);
      for (final id in AvatarCatalog.disguiseIds) {
        expect(_key('locked-pack-avatar-$id'), findsOneWidget);
      }
      expect(
        find.descendant(
          of: _buy,
          matching: find.text(allOffers()[StoreProduct.avatarPack01]!.price),
        ),
        findsOneWidget,
      );
      // Nothing is pre-selected and nothing counts down.
      expect(find.byType(Checkbox), findsNothing);
      expect(find.byType(Switch), findsNothing);
    });

    testWidgets('an animal avatar shows the Animals pack', (tester) async {
      await _open(
        tester,
        FakeStoreService(availableSnapshot()),
        avatarId: 'a40',
      );
      expect(find.text(_en.storeAnimalsTitle), findsOneWidget);
      expect(_key('locked-pack-avatar-a37'), findsOneWidget);
      expect(_key('locked-pack-avatar-a25'), findsNothing);
      expect(_key('store-buy-avatar_pack_02'), findsOneWidget);
    });

    testWidgets('Arabic names the pack and the avatar', (tester) async {
      await _open(
        tester,
        FakeStoreService(availableSnapshot()),
        locale: const Locale('ar'),
      );
      expect(find.text(_ar.storeDisguisesTitle), findsOneWidget);
      expect(find.text(_ar.lockedAvatarSeeStore), findsOneWidget);
    });

    testWidgets(
      'the pack is not on sale and there is no trial: see the store',
      (tester) async {
        final opened = await _open(
          tester,
          FakeStoreService(
            const StoreSnapshot(
              availability: StoreAvailability.unavailable,
              ownership: OwnershipStatus.cached,
            ),
          ),
          trial: FakeAvatarTrialService(),
        );
        expect(_buy, findsNothing);
        expect(_watch, findsNothing);
        expect(_key('locked-see-store'), findsOneWidget);

        await tester.tap(_key('locked-see-store'));
        await tester.pumpAndSettle();
        expect(opened.outcome, LockedAvatarOutcome.openStore);
      },
    );

    testWidgets('close button and drag dismiss return nothing', (tester) async {
      final opened = await _open(tester, FakeStoreService(availableSnapshot()));
      await tester.tap(_key('locked-close'));
      await tester.pumpAndSettle();
      expect(opened.closed, isTrue);
      expect(opened.outcome, isNull);
    });
  });

  group('buying', () {
    testWidgets('Buy starts the store checkout and reports the pack only', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      final analytics = RecordingAnalytics();
      await _open(tester, store, analytics: analytics);

      await tester.tap(_buy);
      await tester.pump();

      expect(store.bought, [StoreProduct.avatarPack01]);
      expect(analytics.names, [
        'avatar_sheet_opened',
        'avatar_sheet_checkout_started',
        'store_checkout_started',
      ]);
      for (final event in analytics.events.whereType<AvatarSheetEvent>()) {
        expect(event.params, {'product': 'avatar_pack_01'});
      }
    });

    testWidgets('while the checkout is open the button spins and is locked', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      await _open(tester, store, trial: FakeAvatarTrialService());
      store.emit(availableSnapshot(buying: StoreProduct.avatarPack01));
      // One pump delivers the cubit's event, one draws it.
      await tester.pump();
      await tester.pump();
      expect(
        find.descendant(
          of: _buy,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.tap(_buy, warnIfMissed: false);
      await tester.pump();
      expect(store.bought, isEmpty);
    });

    testWidgets('once the pack is owned the sheet closes: usable', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      final opened = await _open(tester, store);

      store.emit(availableSnapshot(owned: {StoreProduct.avatarPack01}));
      await tester.pumpAndSettle();

      expect(opened.closed, isTrue);
      expect(opened.outcome, LockedAvatarOutcome.usable);
      expect(_key('locked-avatar-large'), findsNothing);
    });

    testWidgets('the Party Pass opens it too', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final opened = await _open(tester, store);
      store.emit(availableSnapshot(owned: {StoreProduct.partyPass}));
      await tester.pumpAndSettle();
      expect(opened.outcome, LockedAvatarOutcome.usable);
    });

    testWidgets('a pack owned by the time it opens closes at once', (
      tester,
    ) async {
      final opened = await _open(
        tester,
        FakeStoreService(availableSnapshot(owned: {StoreProduct.avatarPack01})),
      );
      expect(opened.outcome, LockedAvatarOutcome.usable);
    });

    testWidgets('pending shows the pending state and nothing is unlocked', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      final opened = await _open(tester, store);
      store.emit(availableSnapshot(pending: {StoreProduct.avatarPack01}));
      await tester.pumpAndSettle();

      expect(opened.closed, isFalse);
      expect(_key('store-pending-avatar_pack_01'), findsOneWidget);
      expect(find.text(_en.storePending), findsOneWidget);
      expect(_buy, findsNothing);
    });

    testWidgets('a failed purchase says so in the sheet; cancel says nothing', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      await _open(tester, store);

      store.emitOutcome(StoreProduct.avatarPack01, StoreOutcomeKind.cancelled);
      await tester.pumpAndSettle();
      expect(_key('locked-purchase-failed'), findsNothing);

      store.emitOutcome(StoreProduct.avatarPack01, StoreOutcomeKind.failed);
      await tester.pumpAndSettle();
      expect(_key('locked-purchase-failed'), findsOneWidget);
      expect(find.text(_en.storePurchaseFailed), findsOneWidget);
      // The icon carries it too: not colour alone.
      expect(find.byIcon(Icons.error_outline_rounded), findsOneWidget);
      expect(_buy, findsOneWidget);
    });
  });

  group('trial', () {
    testWidgets('the ad button is plainly an ad and Buy stays the main one', (
      tester,
    ) async {
      await _open(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: FakeAvatarTrialService(offerable: {'a25'}),
      );
      expect(find.text(_en.lockedAvatarWatchAd), findsOneWidget);
      expect(
        _en.lockedAvatarWatchAd,
        'Watch one ad to use this avatar for 24 hours',
      );
      // Buy above the ad.
      expect(
        tester.getTopLeft(_buy).dy,
        lessThan(tester.getTopLeft(_watch).dy),
      );
      expect(find.byIcon(Icons.ondemand_video_rounded), findsOneWidget);
    });

    testWidgets('only when the service says this avatar may be offered', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a26'});
      await _open(tester, FakeStoreService(availableSnapshot()), trial: trial);
      expect(_watch, findsNothing);
      expect(trial.asked, contains('a25'));
    });

    testWidgets('no trial service (a seat): never offered, never asked', (
      tester,
    ) async {
      await _open(tester, FakeStoreService(availableSnapshot()));
      expect(_watch, findsNothing);
    });

    testWidgets('re-checks the offer when the store changes', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      await _open(tester, store, trial: trial);
      expect(_watch, findsOneWidget);

      trial.offerable = {};
      store.emit(availableSnapshot(pending: {StoreProduct.avatarPack01}));
      await tester.pumpAndSettle();
      expect(_watch, findsNothing);
    });

    testWidgets('re-checks the offer when the trial changes', (tester) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      await _open(tester, FakeStoreService(availableSnapshot()), trial: trial);
      trial.offerable = {};
      trial.emit(_activeFor('a26'));
      await tester.pumpAndSettle();
      expect(_watch, findsNothing);
    });

    testWidgets('watching shows a spinner and locks Buy; earned closes it', (
      tester,
    ) async {
      final store = FakeStoreService(availableSnapshot());
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final analytics = RecordingAnalytics();
      final opened = await _open(
        tester,
        store,
        trial: trial,
        analytics: analytics,
      );

      await tester.tap(_watch);
      await tester.pump();
      expect(trial.watched, ['a25']);
      expect(
        find.descendant(
          of: _watch,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );
      await tester.tap(_buy, warnIfMissed: false);
      await tester.pump();
      expect(store.bought, isEmpty, reason: 'Buy waits while the ad loads');
      // A second tap does not start a second ad.
      await tester.tap(_watch, warnIfMissed: false);
      await tester.pump();
      expect(trial.watched, hasLength(1));

      trial.finishWatch(AvatarTrialResult.earned);
      await tester.pumpAndSettle();

      expect(opened.outcome, LockedAvatarOutcome.usable);
      expect(analytics.names, [
        'avatar_sheet_opened',
        'avatar_trial_started',
        'avatar_trial_earned',
      ]);
    });

    testWidgets('closing the ad early shows nothing and changes nothing', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final analytics = RecordingAnalytics();
      final opened = await _open(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        analytics: analytics,
      );
      await tester.tap(_watch);
      await tester.pump();
      trial.finishWatch(AvatarTrialResult.dismissed);
      await tester.pumpAndSettle();

      expect(opened.closed, isFalse);
      expect(_key('locked-ad-unavailable'), findsNothing);
      expect(_key('locked-purchase-failed'), findsNothing);
      expect(find.byType(SnackBar), findsNothing);
      expect(_watch, findsOneWidget);
      expect(
        find.descendant(
          of: _watch,
          matching: find.byType(CircularProgressIndicator),
        ),
        findsNothing,
      );
      expect(analytics.names.last, 'avatar_trial_dismissed');
    });

    testWidgets('no ad: a short message, and Buy still works', (tester) async {
      final store = FakeStoreService(availableSnapshot());
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final analytics = RecordingAnalytics();
      final opened = await _open(
        tester,
        store,
        trial: trial,
        analytics: analytics,
      );
      await tester.tap(_watch);
      await tester.pump();
      trial.finishWatch(AvatarTrialResult.unavailable);
      await tester.pumpAndSettle();

      expect(opened.closed, isFalse);
      expect(_key('locked-ad-unavailable'), findsOneWidget);
      expect(find.text(_en.lockedAvatarAdUnavailable), findsOneWidget);
      expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
      expect(analytics.names.last, 'avatar_trial_unavailable');

      await tester.tap(_buy);
      await tester.pump();
      expect(store.bought, [StoreProduct.avatarPack01]);
      expect(_key('locked-ad-unavailable'), findsNothing);
    });

    testWidgets('an ad that ends after the sheet closed breaks nothing', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      final analytics = RecordingAnalytics();
      final opened = await _open(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: trial,
        analytics: analytics,
      );
      await tester.tap(_watch);
      await tester.pump();
      await tester.tap(_key('locked-close'));
      await tester.pumpAndSettle();
      expect(opened.closed, isTrue);

      trial.finishWatch(AvatarTrialResult.earned);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(opened.outcome, isNull, reason: 'the service keeps the reward');
      expect(analytics.names, contains('avatar_trial_earned'));
    });

    testWidgets('leaving the sheet cancels the ad that is still loading', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      await _open(tester, FakeStoreService(availableSnapshot()), trial: trial);
      await tester.tap(_watch);
      await tester.pump();
      expect(trial.isCancelled!(), isFalse);

      await tester.tap(_key('locked-close'));
      await tester.pump();
      expect(_key('locked-close'), findsOneWidget, reason: 'still animating');
      expect(trial.isCancelled!(), isTrue);

      await tester.pumpAndSettle();
      expect(trial.isCancelled!(), isTrue);
    });

    testWidgets('a reward while the sheet is closing pops nothing else', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      await _open(tester, FakeStoreService(availableSnapshot()), trial: trial);
      await tester.tap(_watch);
      await tester.pump();
      await tester.tap(_key('locked-close'));
      await tester.pump();

      trial.finishWatch(AvatarTrialResult.earned);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('open'), findsOneWidget, reason: 'the screen below');
    });

    testWidgets('an offer withdrawn before the tap starts no ad', (
      tester,
    ) async {
      final trial = FakeAvatarTrialService(offerable: {'a25'});
      await _open(tester, FakeStoreService(availableSnapshot()), trial: trial);
      trial.offerable = {};
      await tester.tap(_watch);
      await tester.pump();
      expect(trial.watched, isEmpty);
    });
  });

  group('layout and semantics', () {
    testWidgets('the avatar, the pack and the buttons are labelled', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await _open(
        tester,
        FakeStoreService(availableSnapshot()),
        trial: FakeAvatarTrialService(offerable: {'a25'}),
      );

      expect(
        find.bySemanticsLabel('Avatar 25 from the ${_en.storeDisguisesTitle}'),
        findsOneWidget,
      );
      final buy = tester.getSemantics(_buy);
      expect(
        buy.label,
        contains(allOffers()[StoreProduct.avatarPack01]!.price),
      );
      expect(buy.hint, 'Buys the ${_en.storeDisguisesTitle}');
      expect(buy.flagsCollection.isButton, isTrue);
      expect(
        tester.getSemantics(_watch).label,
        contains(_en.lockedAvatarWatchAd),
      );
      expect(
        tester.getSemantics(_key('locked-close')).tooltip,
        _en.lockedAvatarClose,
      );
      handle.dispose();
    });

    for (final locale in ['en', 'ar']) {
      for (final dark in [true, false]) {
        testWidgets('fits 320x640 at text 1.3 and scrolls to the end '
            '($locale, ${dark ? 'dark' : 'light'})', (tester) async {
          await _open(
            tester,
            FakeStoreService(availableSnapshot()),
            trial: FakeAvatarTrialService(offerable: {'a25'}),
            locale: Locale(locale),
            textScale: 1.3,
            size: const Size(320, 640),
            dark: dark,
          );
          expect(tester.takeException(), isNull);
          await tester.scrollUntilVisible(
            _key('locked-see-store'),
            100,
            scrollable: find.byType(Scrollable).last,
          );
          expect(_key('locked-see-store'), findsOneWidget);
          expect(tester.takeException(), isNull);
          // The ad button is reachable too, with its long label wrapped.
          await tester.scrollUntilVisible(
            _watch,
            -100,
            scrollable: find.byType(Scrollable).last,
          );
          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}
