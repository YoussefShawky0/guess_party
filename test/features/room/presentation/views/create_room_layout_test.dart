import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/domain/entities/rematch_seed.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_strip.dart';
import 'package:guess_party/features/room/presentation/views/widgets/category_table_scene.dart';
import 'package:guess_party/features/room/presentation/views/widgets/mode_switch.dart';
import 'package:guess_party/shared/design/shimmer.dart';

import '../../../../helpers/critical_layout.dart';
import 'create_room_test_support.dart';

class _Setup {
  const _Setup(this.name, this.size, this.textScale, this.keyboard);

  final String name;
  final Size size;
  final double textScale;
  final double keyboard;
}

const _setups = [
  _Setup('320x568 text 1.3', Size(320, 568), 1.3, 0),
  _Setup('360x640 keyboard 280', Size(360, 640), 1, 280),
];

/// Scrolls [finder] into view, taps it and lets everything settle.
Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Rect _bar(WidgetTester tester) =>
    tester.getRect(find.byKey(const Key('setup-bottom-bar')));

void main() {
  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets(
      'create room and ten-player roster at $size scale $scale ${locale.languageCode}',
      (tester) async {
        await pumpCreateRoom(
          tester,
          locale: locale,
          textScale: scale,
          size: size,
        );
        await expectReachableAction(tester, primaryButton(), size);
        await expectReachableAction(
          tester,
          find.byKey(const Key('page-header-back')),
          size,
        );
        await goToRoster(tester);
        for (var i = 0; i < 6; i++) {
          await _tap(tester, find.byKey(const Key('roster-add-player')));
        }
        for (var i = 0; i < 10; i++) {
          final field = find.byKey(Key('roster-field-$i'));
          await tester.ensureVisible(field);
          await tester.enterText(
            field,
            '${wideName.substring(1)}${String.fromCharCode(65 + i)}',
          );
          await tester.pump();
        }
        await expectReachableAction(tester, primaryButton(), size);
      },
    );
  }

  for (final width in [320.0, 390.0]) {
    for (final locale in ['ar', 'en']) {
      testWidgets('the loading layout matches the real one at $width in '
          '$locale', (tester) async {
        final store = FakeSetupStore()..slow = Completer<SavedRoomSetup>();
        await pumpCreateRoom(
          tester,
          locale: Locale(locale),
          size: Size(width, 640),
          textScale: 1.3,
          userId: 'u1',
          store: store,
          settle: false,
        );

        final loading = find.byKey(const Key('create-room-setup-loading'));
        final blocks = find.descendant(
          of: loading,
          matching: find.byType(ShimmerBlock),
        );
        expect(blocks, findsNWidgets(5), reason: 'switch, hint, 3 tiles');
        final loadingRect = tester.getRect(loading);
        final placeholders = [
          for (var i = 0; i < 5; i++) tester.getRect(blocks.at(i)),
        ];
        expect(tester.takeException(), isNull);

        store.slow!.complete(const SavedRoomSetup());
        await tester.pump();
        await tester.pump();
        expect(loading, findsNothing);
        final tiles = [
          for (final id in ['setup-rounds', 'setup-hint-time', 'setup-players'])
            tester.getRect(find.byKey(Key(id))),
        ];
        final switcher = tester.getRect(find.byType(ModeSwitch));
        expect(switcher, placeholders[0]);
        for (var i = 0; i < 3; i++) {
          expect(tiles[i], placeholders[2 + i], reason: 'tile $i');
        }
        expect(tiles.last.bottom, loadingRect.bottom);
        expect(tester.takeException(), isNull);
      });
    }
  }
  for (final setup in _setups) {
    for (final locale in ['ar', 'en']) {
      for (final dark in [true, false]) {
        final label = '${setup.name}, $locale, ${dark ? 'dark' : 'light'}';

        testWidgets('both steps fit without overflow: $label', (tester) async {
          await pumpCreateRoom(
            tester,
            locale: Locale(locale),
            theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
            size: setup.size,
            textScale: setup.textScale,
            keyboard: setup.keyboard,
          );
          expect(tester.takeException(), isNull, reason: 'online step 1');

          for (final id in [
            'setup-rounds',
            'setup-hint-time',
            'setup-players',
          ]) {
            await _tap(tester, find.byKey(Key(id)));
            expect(tester.takeException(), isNull, reason: id);
            await _tap(tester, find.byKey(const Key('setup-sheet-ok')));
          }

          await openAllCategories(tester);
          expect(tester.takeException(), isNull, reason: 'all categories');
          await tester.ensureVisible(sheetTile('islamic_figures'));
          await tester.tap(sheetTile('islamic_figures'));
          await tester.pumpAndSettle();

          await _tap(tester, find.byKey(const Key('mode-local')));
          expect(tester.takeException(), isNull, reason: 'shared step 1');

          await _tap(tester, primaryButton());
          expect(find.byKey(const Key('roster-field-0')), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'step 2');

          await _tap(tester, find.byKey(const Key('roster-field-3')));
          await tester.enterText(
            find.byKey(const Key('roster-field-3')),
            'Alexander The Great',
          );
          // Done on the last row: every problem shows.
          await tester.testTextInput.receiveAction(TextInputAction.done);
          await tester.pumpAndSettle();
          expect(find.byKey(const Key('roster-error-3')), findsOneWidget);
          expect(tester.takeException(), isNull, reason: 'step 2 with errors');

          // The pinned bar stays on screen, above the keyboard.
          final bar = _bar(tester);
          expect(
            bar.bottom,
            lessThanOrEqualTo(setup.size.height - setup.keyboard + 0.5),
          );
          expect(bar.top, greaterThan(0));
        });
      }
    }
  }
  for (final locale in ['ar', 'en']) {
    testWidgets('the saved group card fits at 320x568 text 1.3 ($locale)', (
      tester,
    ) async {
      final store = FakeSetupStore(
        const SavedRoomSetup(
          lastMode: 'local',
          group: LocalGroup(
            names: ['Alexander', 'Bartholomew', 'Christopher', 'Maximilian'],
            avatarIds: [null, null, null, null],
          ),
        ),
      );
      await pumpCreateRoom(
        tester,
        locale: Locale(locale),
        size: const Size(320, 568),
        textScale: 1.3,
        userId: 'u1',
        store: store,
      );
      await _tap(tester, primaryButton());
      expect(find.byKey(const Key('saved-group-use')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  group('the page around the scene', () {
    Future<CreateRoomRig> pumpWithStatusBar(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
      ThemeData? theme,
      Size size = const Size(360, 640),
      RematchSeed? rematch,
      ScriptedCubit? cubit,
    }) {
      tester.view.padding = const FakeViewPadding(top: 24);
      tester.view.viewPadding = const FakeViewPadding(top: 24);
      return pumpCreateRoom(
        tester,
        locale: locale,
        theme: theme,
        size: size,
        rematch: rematch,
        cubit: cubit,
        extraRoutes: [
          GoRoute(
            path: AppRoutes.home,
            builder: (_, _) => const Scaffold(body: Text('home')),
          ),
        ],
      );
    }

    for (final dark in [true, false]) {
      testWidgets('the scene is drawn behind the status bar, counted once '
          '(${dark ? 'dark' : 'light'})', (tester) async {
        await pumpWithStatusBar(
          tester,
          theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
        );

        expect(tester.getTopLeft(find.byType(CategoryTableScene)).dy, 0);
        expect(tester.getSize(find.byType(CategoryTableScene)).width, 360);
        expect(theScene(tester).topInset, 24);
        final region = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.ancestor(
            of: find.byType(CategoryTableScene),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ),
        );
        expect(region.value, SystemUiOverlayStyle.light);
        expect(
          tester.getRect(find.byKey(const Key('page-header-back'))).top,
          greaterThanOrEqualTo(24),
        );
        expect(
          tester.getTopLeft(find.byType(CategoryStrip)).dy,
          tester.getRect(find.byType(CategoryTableScene)).bottom + 14,
        );
      });
    }

    testWidgets('step 2 keeps its header below the status bar', (tester) async {
      await pumpWithStatusBar(tester);
      await goToRoster(tester);
      expect(
        tester.getRect(find.byKey(const Key('roster-back'))).top,
        greaterThanOrEqualTo(24),
      );
      expect(find.byKey(const Key('page-header-back')), findsOneWidget);
    });

    for (final locale in ['ar', 'en']) {
      testWidgets('the back button is 44 and sits at the start ($locale)', (
        tester,
      ) async {
        await pumpWithStatusBar(tester, locale: Locale(locale));
        final back = find.byKey(const Key('page-header-back'));
        final size = tester.getSize(back);
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
        final centre = tester.getCenter(back).dx;
        expect(centre, locale == 'ar' ? greaterThan(180) : lessThan(180));
      });
    }

    testWidgets('back leaves the form', (tester) async {
      await pumpWithStatusBar(tester);
      await tester.tap(find.byKey(const Key('page-header-back')));
      await tester.pumpAndSettle();
      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('back does nothing while the room is made', (tester) async {
      final cubit = ScriptedCubit()..hold = Completer<void>();
      await pumpWithStatusBar(tester, cubit: cubit);
      await tapPrimary(tester);
      await tester.tap(find.byKey(const Key('page-header-back')));
      await tester.pump();
      expect(find.byKey(const Key('mode-online')), findsOneWidget);
      expect(find.text('home'), findsNothing);
      cubit.hold!.complete();
      await tester.pumpAndSettle();
    });

    testWidgets('the back button stays while the page scrolls', (tester) async {
      await pumpWithStatusBar(tester, size: const Size(360, 330));
      final back = find.byKey(const Key('page-header-back'));
      final before = tester.getRect(back);
      await tester.drag(
        find.byKey(const ValueKey('create-room-step-1')),
        const Offset(0, -300),
      );
      await tester.pump();
      final scrollable = tester.state<ScrollableState>(
        find
            .descendant(
              of: find.byKey(const ValueKey('create-room-step-1')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(scrollable.position.pixels, greaterThan(0));
      expect(tester.getRect(back), before);
    });

    for (final locale in ['ar', 'en']) {
      testSemantics('a screen reader meets the back button and the header '
          'first ($locale)', (tester) async {
        await pumpWithStatusBar(tester, locale: Locale(locale));
        final labels = [
          for (final node in tester.semantics.simulatedAccessibilityTraversal())
            node.label,
        ];
        final back = labels.indexOf(
          tester.getSemantics(find.byKey(const Key('page-header-back'))).label,
        );
        final header = labels.indexOf(
          locale == 'ar' ? 'افتح الغرفة' : 'Create Room',
        );
        final mode = labels.indexOf(
          locale == 'ar' ? 'هتلعبوا إزاي؟' : 'Game Mode',
        );
        expect(back, isNonNegative, reason: '$labels');
        expect(header, isNonNegative, reason: '$labels');
        expect(mode, isNonNegative, reason: '$labels');
        expect(back, lessThan(mode));
        expect(header, lessThan(mode));
      });
    }

    testSemantics('Create Room is a header with no drawn title', (
      tester,
    ) async {
      await pumpWithStatusBar(tester);
      final headers = find.semantics
          .byLabel('Create Room')
          .evaluate()
          .where((node) => node.flagsCollection.isHeader);
      expect(headers, hasLength(1));
      expect(
        find.descendant(
          of: find.byKey(const Key('page-header-back')),
          matching: find.text('Create Room'),
        ),
        findsNothing,
      );
    });

    testWidgets('a rematch draws Play Again beside the back button', (
      tester,
    ) async {
      await pumpWithStatusBar(
        tester,
        rematch: const RematchSeed(
          previousRoomId: 'old',
          gameMode: 'online',
          category: 'foods',
          maxRounds: 7,
          maxPlayers: 6,
          roundDuration: 420,
        ),
      );
      final title = tester.getRect(find.text('Play Again'));
      final back = tester.getRect(find.byKey(const Key('page-header-back')));
      expect(title.left, greaterThanOrEqualTo(back.right));
      expect(title.center.dy, closeTo(back.center.dy, 4));
    });
  });

  testWidgets('Create is visible without scrolling at 360x640', (tester) async {
    await pumpCreateRoom(tester, size: const Size(360, 640));
    final button = tester.getRect(primaryButton());
    expect(button.top, greaterThanOrEqualTo(0));
    expect(button.bottom, lessThanOrEqualTo(640));
    expect(button.height, greaterThanOrEqualTo(48));
    // The form itself is longer than what is left: the bar is pinned.
    expect(
      find.byKey(const Key('setup-disabled-reason')),
      findsNothing,
      reason: 'enabled: no reason line',
    );
  });

  testWidgets('the bar stays above the keyboard at 360x640', (tester) async {
    await pumpCreateRoom(tester, size: const Size(360, 640), keyboard: 280);
    final button = tester.getRect(primaryButton());
    expect(button.bottom, lessThanOrEqualTo(640 - 280));
  });

  testWidgets('a tablet keeps the content 564 wide and centred', (
    tester,
  ) async {
    await pumpCreateRoom(tester, size: const Size(1000, 800));
    final switcher = tester.getRect(find.byType(ModeSwitch));
    expect(switcher.width, closeTo(564, 0.5));
    expect(switcher.center.dx, closeTo(500, 0.5));

    final button = tester.getRect(primaryButton());
    expect(button.width, lessThanOrEqualTo(564));
    expect(button.center.dx, closeTo(500, 0.5));
    // The bar itself spans the screen.
    expect(_bar(tester).width, 1000);

    await tapSharedMode(tester);
    await tester.pump();
    await tapPrimary(tester);
    await tester.pumpAndSettle();
    final field = tester.getRect(find.byKey(const Key('roster-field-0')));
    expect(field.right - field.left, lessThan(564));
    expect(field.center.dx, closeTo(500, 40));
  });

  group('the focused row stays above the keyboard', () {
    testWidgets('while moving down with Next, 360x640 keyboard 280', (
      tester,
    ) async {
      await pumpCreateRoom(tester, size: const Size(360, 640), keyboard: 280);
      await tapSharedMode(tester);
      await tester.pump();
      await tapPrimary(tester);
      await tester.pumpAndSettle();
      for (var i = 0; i < 6; i++) {
        await tester.ensureVisible(find.byKey(const Key('roster-add-player')));
        await tester.tap(find.byKey(const Key('roster-add-player')));
        await tester.pumpAndSettle();
      }

      await _tap(tester, find.byKey(const Key('roster-field-0')));
      for (var row = 0; row < 10; row++) {
        final field = tester.getRect(find.byKey(Key('roster-field-$row')));
        expect(
          field.bottom,
          lessThanOrEqualTo(_bar(tester).top + 0.5),
          reason: 'row $row is hidden by the bar or the keyboard',
        );
        expect(field.top, greaterThanOrEqualTo(kToolbarHeight - 0.5));
        if (row < 9) {
          await tester.testTextInput.receiveAction(TextInputAction.next);
          await tester.pumpAndSettle();
        }
      }
      expect(tester.takeException(), isNull);
    });
  });
}
