import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/avatar_picker_sheet.dart';

import '../../helpers/game_ui_helpers.dart';

Future<void> _open(
  WidgetTester tester, {
  required void Function(AvatarPickerResult?) onResult,
  String? selectedId,
  String locale = 'en',
  double textScale = 1,
  Size size = const Size(400, 800),
  bool Function(String id) canUse = AvatarCatalog.isFree,
  bool storeAvailable = false,
  String? trialId,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.darkTheme,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: Locale(locale),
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
              onPressed: () async => onResult(
                await showAvatarPicker(
                  context,
                  selectedId: selectedId,
                  canUse: canUse,
                  storeAvailable: storeAvailable,
                  trialId: trialId,
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

Finder _option(String id) => find.byKey(Key('avatar-option-$id'));

Future<void> _reveal(WidgetTester tester, String id) =>
    tester.scrollUntilVisible(
      _option(id),
      200,
      scrollable: find.byType(Scrollable).last,
    );

bool _pack1Only(String id) =>
    AvatarCatalog.isFree(id) || AvatarCatalog.disguiseIds.contains(id);

void main() {
  setUpAll(loadGameFonts);

  testWidgets('shows the title and returns the tapped avatar id', (
    tester,
  ) async {
    AvatarPickerResult? result;
    var called = false;
    await _open(
      tester,
      onResult: (r) {
        result = r;
        called = true;
      },
    );

    expect(find.text('Choose your avatar'), findsOneWidget);
    await tester.tap(_option('a02'));
    await tester.pumpAndSettle();

    expect(called, isTrue);
    expect(result, isA<AvatarPicked>().having((r) => r.id, 'id', 'a02'));
    expect(find.text('Choose your avatar'), findsNothing);
  });

  testWidgets('marks only the selected avatar and tiles are big enough', (
    tester,
  ) async {
    await _open(tester, onResult: (_) {}, selectedId: 'a01');

    expect(find.byKey(const Key('avatar-selected-badge')), findsOneWidget);
    final selected = _option('a01');
    expect(
      find.descendant(
        of: selected,
        matching: find.byKey(const Key('avatar-selected-badge')),
      ),
      findsOneWidget,
    );
    final size = tester.getSize(selected);
    expect(size.width, greaterThanOrEqualTo(64));
    expect(size.height, greaterThanOrEqualTo(64));

    final semantics = tester.getSemantics(selected);
    expect(semantics.label, 'Avatar 1');
    expect(semantics.flagsCollection.isSelected.name, isNot('none'));
  });

  group('paid sections', () {
    testWidgets('free only by default: no paid section, no lock', (
      tester,
    ) async {
      await _open(tester, onResult: (_) {});

      expect(find.text('Free'), findsOneWidget);
      expect(find.text('Disguises'), findsNothing);
      expect(find.text('Animals'), findsNothing);
      expect(_option('a25'), findsNothing);
      expect(find.byKey(const Key('avatar-lock-badge')), findsNothing);
    });

    testWidgets('a store that is down hides an unowned pack, unless selected', (
      tester,
    ) async {
      await _open(
        tester,
        onResult: (_) {},
        selectedId: 'a30',
        canUse: _pack1Only,
      );
      // Pack 1 is owned: shown. Pack 2 is not owned and the store is down.
      expect(find.text('Disguises'), findsOneWidget);
      expect(find.text('Animals'), findsNothing);
    });

    testWidgets('the selected avatar keeps its section even when locked', (
      tester,
    ) async {
      await _open(tester, onResult: (_) {}, selectedId: 'a40');
      expect(find.text('Animals'), findsOneWidget);
      expect(find.text('Disguises'), findsNothing);
      await _reveal(tester, 'a40');
      expect(
        find.descendant(
          of: _option('a40'),
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsOneWidget,
      );
    });

    testWidgets('locked avatars are visible, labelled, and open the store', (
      tester,
    ) async {
      AvatarPickerResult? result;
      await _open(tester, onResult: (r) => result = r, storeAvailable: true);
      expect(find.text('Disguises'), findsOneWidget);
      expect(find.text('Animals'), findsOneWidget);

      await _reveal(tester, 'a25');
      expect(
        find.descendant(
          of: _option('a25'),
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsOneWidget,
      );
      // Fully visible: no opacity or colour filter over the picture.
      expect(
        find.descendant(of: _option('a25'), matching: find.byType(Opacity)),
        findsNothing,
      );
      expect(
        find.descendant(
          of: _option('a25'),
          matching: find.byType(ColorFiltered),
        ),
        findsNothing,
      );
      expect(
        tester.getSemantics(_option('a25')).label,
        'Avatar 25, locked. Shows how to get it',
      );

      await tester.tap(_option('a25'));
      await tester.pumpAndSettle();
      expect(
        result,
        isA<AvatarPickerLocked>().having((r) => r.id, 'id', 'a25'),
      );
      expect(find.text('Choose your avatar'), findsNothing);
    });

    testWidgets('an owned pack is usable and free ones stay unlocked', (
      tester,
    ) async {
      AvatarPickerResult? result;
      await _open(
        tester,
        onResult: (r) => result = r,
        storeAvailable: true,
        canUse: _pack1Only,
      );
      await _reveal(tester, 'a25');
      expect(
        find.descendant(
          of: _option('a25'),
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsNothing,
      );
      await _reveal(tester, 'a37');
      expect(
        find.descendant(
          of: _option('a37'),
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsOneWidget,
      );
      expect(
        tester.getSemantics(_option('a37')).label,
        'Avatar 37, locked. Shows how to get it',
      );

      await _reveal(tester, 'a30');
      await tester.tap(_option('a30'));
      await tester.pumpAndSettle();
      expect(result, isA<AvatarPicked>().having((r) => r.id, 'id', 'a30'));
    });

    testWidgets('opened again after buying, the new avatars are usable', (
      tester,
    ) async {
      var owned = false;
      AvatarPickerResult? result;
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                // Read at the moment of opening, like the real callers.
                onPressed: () async => result = await showAvatarPicker(
                  context,
                  selectedId: null,
                  storeAvailable: true,
                  canUse: owned ? (_) => true : AvatarCatalog.isFree,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await _reveal(tester, 'a48');
      await tester.tap(_option('a48'));
      await tester.pumpAndSettle();
      expect(
        result,
        isA<AvatarPickerLocked>().having((r) => r.id, 'id', 'a48'),
      );

      owned = true;
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await _reveal(tester, 'a48');
      expect(find.byKey(const Key('avatar-lock-badge')), findsNothing);
      await tester.tap(_option('a48'));
      await tester.pumpAndSettle();
      expect(result, isA<AvatarPicked>().having((r) => r.id, 'id', 'a48'));
    });
  });

  group('24-hour trial avatar', () {
    bool usesTrial(String id) => AvatarCatalog.isFree(id) || id == 'a25';

    testWidgets('is usable, badged "24h" with a spoken label, not locked', (
      tester,
    ) async {
      AvatarPickerResult? result;
      await _open(
        tester,
        onResult: (r) => result = r,
        storeAvailable: true,
        canUse: usesTrial,
        trialId: 'a25',
      );
      await _reveal(tester, 'a25');

      expect(
        find.descendant(
          of: _option('a25'),
          matching: find.byKey(const Key('avatar-trial-badge')),
        ),
        findsOneWidget,
      );
      expect(find.text('24h'), findsOneWidget);
      expect(
        find.descendant(
          of: _option('a25'),
          matching: find.byKey(const Key('avatar-lock-badge')),
        ),
        findsNothing,
      );
      expect(
        tester.getSemantics(_option('a25')).label,
        'Avatar 25, on a 24-hour trial',
      );

      await tester.tap(_option('a25'));
      await tester.pumpAndSettle();
      expect(result, isA<AvatarPicked>().having((r) => r.id, 'id', 'a25'));
    });

    testWidgets('no badge for a trial id that is not usable', (tester) async {
      await _open(
        tester,
        onResult: (_) {},
        storeAvailable: true,
        trialId: 'a25',
      );
      await _reveal(tester, 'a25');
      expect(find.byKey(const Key('avatar-trial-badge')), findsNothing);
      expect(find.byKey(const Key('avatar-lock-badge')), findsWidgets);
    });

    testWidgets('no badge for a usable avatar that is not on trial', (
      tester,
    ) async {
      await _open(
        tester,
        onResult: (_) {},
        storeAvailable: true,
        canUse: usesTrial,
      );
      await _reveal(tester, 'a25');
      expect(find.byKey(const Key('avatar-trial-badge')), findsNothing);
    });

    for (final locale in ['en', 'ar']) {
      testWidgets('badge fits at 320 px, text 1.3 ($locale)', (tester) async {
        await _open(
          tester,
          onResult: (_) {},
          locale: locale,
          size: const Size(320, 640),
          textScale: 1.3,
          storeAvailable: true,
          canUse: usesTrial,
          trialId: 'a25',
        );
        await _reveal(tester, 'a25');
        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('avatar-trial-badge')), findsOneWidget);
      });
    }
  });

  for (final locale in ['en', 'ar']) {
    testWidgets('does not overflow at text scale 2.0 ($locale)', (
      tester,
    ) async {
      await _open(
        tester,
        onResult: (_) {},
        locale: locale,
        textScale: 2,
        selectedId: 'a24',
      );

      expect(tester.takeException(), isNull);
      // The last avatar is reachable by scrolling.
      await _reveal(tester, AvatarCatalog.freeIds.last);
      expect(tester.takeException(), isNull);
    });

    for (final (size, scale) in [
      (const Size(320, 640), 1.3),
      (const Size(360, 640), 1.0),
    ]) {
      testWidgets(
        'locked and owned packs do not overflow ($locale ${size.width.toInt()}'
        'x${size.height.toInt()} @$scale)',
        (tester) async {
          await _open(
            tester,
            onResult: (_) {},
            locale: locale,
            size: size,
            textScale: scale,
            selectedId: 'a30',
            storeAvailable: true,
            canUse: _pack1Only,
          );
          expect(tester.takeException(), isNull);
          await _reveal(tester, 'a48');
          expect(tester.takeException(), isNull);
          expect(find.byKey(const Key('avatar-lock-badge')), findsWidgets);
        },
      );
    }
  }
}
