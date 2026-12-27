import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/app_icon_service.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/presentation/views/app_icon_view.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/l10n/app_localizations_ar.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../../helpers/app_icon_fakes.dart';

final _ar = AppLocalizationsAr();
final _en = AppLocalizationsEn();

Future<void> _pump(
  WidgetTester tester,
  FakeAppIconService service, {
  Locale locale = const Locale('ar'),
  Size size = const Size(390, 900),
  double textScale = 1,
  ThemeData? theme,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      theme: theme ?? AppTheme.darkTheme,
      locale: locale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: AppIconView(service: service),
    ),
  );
  await tester.pump();
}

Finder _tile(LauncherIcon icon) =>
    find.byKey(Key('app-icon-tile-${icon.name}'));

Future<void> _choose(WidgetTester tester, LauncherIcon icon) async {
  await tester.ensureVisible(_tile(icon));
  await tester.tap(_tile(icon));
  await tester.pump();
}

GameButton _button(WidgetTester tester) =>
    tester.widget<GameButton>(find.byKey(const Key('app-icon-button')));

String _heroAsset(WidgetTester tester) {
  final image = tester.widget<Image>(
    find.descendant(
      of: find.byKey(const Key('app-icon-hero')),
      matching: find.byType(Image),
    ),
  );
  return (image.image as ResizeImage).imageProvider is AssetImage
      ? ((image.image as ResizeImage).imageProvider as AssetImage).assetName
      : '';
}

void main() {
  group('App icon page', () {
    testWidgets('shows the icon in use in the hero, with the right captions', (
      tester,
    ) async {
      await _pump(tester, FakeAppIconService());
      expect(_heroAsset(tester), LauncherIcon.classic.asset);
      expect(find.text('Guess Party'), findsOneWidget);
      expect(find.text(_ar.appIconTitle), findsOneWidget);
      expect(find.text(_ar.appIconPack), findsOneWidget);
      // The note at the end of the pack header and one caption per pack tile.
      expect(find.text(_ar.appIconSoon), findsNWidgets(6));
      expect(find.text(_ar.appIconInUse), findsNWidgets(2)); // tile + button
      expect(find.text(_ar.appIconFree), findsNWidgets(2)); // header + sunset
      expect(_button(tester).onPressed, isNull);
    });

    testWidgets('lays the tiles out: 2 free, then 3 and 2 of the pack', (
      tester,
    ) async {
      await _pump(tester, FakeAppIconService());
      double top(LauncherIcon i) => tester.getTopLeft(_tile(i)).dy;
      double left(LauncherIcon i) => tester.getTopLeft(_tile(i)).dx;
      expect(top(LauncherIcon.classic), top(LauncherIcon.sunset));
      expect(top(LauncherIcon.night), top(LauncherIcon.door));
      expect(top(LauncherIcon.night), top(LauncherIcon.face));
      expect(top(LauncherIcon.shadow), top(LauncherIcon.lens));
      expect(top(LauncherIcon.sunset), lessThan(top(LauncherIcon.night)));
      expect(top(LauncherIcon.night), lessThan(top(LauncherIcon.shadow)));
      // Arabic: the first of a row is on the right.
      expect(
        left(LauncherIcon.classic),
        greaterThan(left(LauncherIcon.sunset)),
      );
      expect(left(LauncherIcon.night), greaterThan(left(LauncherIcon.door)));
    });

    testWidgets('a free icon can be chosen, shown and applied', (tester) async {
      final service = FakeAppIconService();
      await _pump(tester, service);
      await _choose(tester, LauncherIcon.sunset);
      expect(_heroAsset(tester), LauncherIcon.sunset.asset);
      expect(find.text(_ar.appIconUse), findsOneWidget);
      expect(find.byKey(const Key('app-icon-note')), findsOneWidget);
      expect(find.text(_ar.appIconNote), findsOneWidget);
      expect(_button(tester).variant, GameButtonVariant.reward);

      await tester.tap(find.byKey(const Key('app-icon-button')));
      await tester.pump();
      await tester.pump();
      expect(service.applied, [LauncherIcon.sunset]);
      expect(find.text(_ar.appIconChanged), findsOneWidget);
      expect(find.byKey(const Key('app-icon-note')), findsNothing);
      expect(_button(tester).onPressed, isNull);
      expect(
        tester.getSemantics(_tile(LauncherIcon.sunset)),
        matchesSemantics(
          label: '${_ar.appIconSunset}, ${_ar.appIconInUse}',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('a pack icon is shown but never applied', (tester) async {
      final service = FakeAppIconService();
      await _pump(tester, service);
      await _choose(tester, LauncherIcon.night);
      expect(_heroAsset(tester), LauncherIcon.night.asset);
      expect(find.text(_ar.appIconPackSoon), findsOneWidget);
      expect(find.byKey(const Key('app-icon-note')), findsNothing);
      expect(_button(tester).onPressed, isNull);
      await tester.tap(find.byKey(const Key('app-icon-button')));
      await tester.pump();
      expect(service.applied, isEmpty);
    });

    testWidgets('a pack icon already on the phone shows as in use', (
      tester,
    ) async {
      await _pump(tester, FakeAppIconService(icon: LauncherIcon.lens));
      await tester.pump();
      expect(_heroAsset(tester), LauncherIcon.lens.asset);
      expect(find.text(_ar.appIconInUse), findsNWidgets(2));
      expect(_button(tester).onPressed, isNull);
      // Looking at another icon and coming back.
      await _choose(tester, LauncherIcon.sunset);
      expect(find.text(_ar.appIconUse), findsOneWidget);
    });

    testWidgets('taps are ignored while the change is being applied', (
      tester,
    ) async {
      final service = FakeAppIconService()..hold = Completer<void>();
      await _pump(tester, service);
      await _choose(tester, LauncherIcon.sunset);
      await tester.tap(find.byKey(const Key('app-icon-button')));
      await tester.pump();
      expect(_button(tester).isLoading, isTrue);

      await _choose(tester, LauncherIcon.classic);
      await tester.tap(find.byKey(const Key('app-icon-button')));
      await tester.pump();
      expect(_heroAsset(tester), LauncherIcon.sunset.asset);
      expect(service.applied, [LauncherIcon.sunset]);

      service.hold!.complete();
      await tester.pump();
      await tester.pump();
      expect(_button(tester).isLoading, isFalse);
      expect(find.text(_ar.appIconChanged), findsOneWidget);
    });

    testWidgets('a refused change keeps the old icon and says so', (
      tester,
    ) async {
      final service = FakeAppIconService()..failApply = true;
      await _pump(tester, service);
      await _choose(tester, LauncherIcon.sunset);
      await tester.tap(find.byKey(const Key('app-icon-button')));
      await tester.pump();
      await tester.pump();
      expect(find.text(_ar.appIconFailed), findsOneWidget);
      expect(find.text(_ar.appIconChanged), findsNothing);
      // Classic is still the one in use; sunset is only looked at.
      expect(find.text(_ar.appIconInUse), findsOneWidget);
      expect(find.text(_ar.appIconUse), findsOneWidget);
      expect(_button(tester).isLoading, isFalse);
    });

    testWidgets('a failed read shows classic in use, not a dead page', (
      tester,
    ) async {
      final service = FakeAppIconService(icon: LauncherIcon.sunset)
        ..failRead = true;
      await _pump(tester, service);
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(_heroAsset(tester), LauncherIcon.classic.asset);
      expect(find.text(_ar.appIconInUse), findsNWidgets(2));
      await _choose(tester, LauncherIcon.sunset);
      expect(find.text(_ar.appIconUse), findsOneWidget);
    });

    testWidgets('reads the icon again when the app comes back', (tester) async {
      final service = FakeAppIconService();
      await _pump(tester, service);
      expect(service.reads, 1);
      service.icon = LauncherIcon.sunset;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(service.reads, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      await tester.pump();
      expect(service.reads, 2);
      expect(_heroAsset(tester), LauncherIcon.sunset.asset);
      expect(
        tester.getSemantics(_tile(LauncherIcon.sunset)).label,
        '${_ar.appIconSunset}, ${_ar.appIconInUse}',
      );
    });

    testWidgets('leaving while a change is pending is safe', (tester) async {
      final service = FakeAppIconService()..hold = Completer<void>();
      await _pump(tester, service);
      await _choose(tester, LauncherIcon.sunset);
      await tester.tap(find.byKey(const Key('app-icon-button')));
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      service.hold!.complete();
      await tester.pump();
      expect(tester.takeException(), isNull);
    });

    testWidgets('says the names and states in English', (tester) async {
      await _pump(tester, FakeAppIconService(), locale: const Locale('en'));
      expect(find.text(_en.appIconTitle), findsOneWidget);
      expect(find.text(_en.appIconPack), findsOneWidget);
      expect(find.text(_en.appIconClassic), findsOneWidget);
      await _choose(tester, LauncherIcon.lens);
      expect(find.text(_en.appIconPackSoon), findsOneWidget);
    });

    for (final locale in const [Locale('ar'), Locale('en')]) {
      for (final light in [true, false]) {
        testWidgets(
          'fits a 320 wide phone at text scale 2 (${locale.languageCode}, '
          '${light ? 'light' : 'dark'}) and scrolls',
          (tester) async {
            await _pump(
              tester,
              FakeAppIconService(),
              locale: locale,
              size: const Size(320, 640),
              textScale: 2,
              theme: light ? AppTheme.lightTheme : AppTheme.darkTheme,
            );
            expect(tester.takeException(), isNull);
            await _choose(tester, LauncherIcon.sunset);
            expect(tester.takeException(), isNull);
            // The button is reachable by scrolling.
            await tester.scrollUntilVisible(
              find.byKey(const Key('app-icon-note')),
              200,
              scrollable: find.byType(Scrollable).first,
            );
            expect(find.byKey(const Key('app-icon-note')), findsOneWidget);
            // The tiles of a row of three keep their pictures inside.
            for (final icon in LauncherIcon.values) {
              final rect = tester.getRect(_tile(icon));
              expect(rect.width, lessThanOrEqualTo(320));
              expect(rect.left, greaterThanOrEqualTo(0));
              expect(rect.right, lessThanOrEqualTo(320));
            }
          },
        );
      }
    }

    testWidgets('tiles are 48 dp buttons for a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      await _pump(tester, FakeAppIconService());
      await _choose(tester, LauncherIcon.door);
      for (final icon in LauncherIcon.values) {
        expect(tester.getSize(_tile(icon)).height, greaterThanOrEqualTo(48));
        expect(tester.getSize(_tile(icon)).width, greaterThanOrEqualTo(48));
      }
      expect(
        tester.getSemantics(_tile(LauncherIcon.door)),
        matchesSemantics(
          label: '${_ar.appIconDoor}, ${_ar.appIconSoon}',
          isButton: true,
          isSelected: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(_tile(LauncherIcon.classic)),
        matchesSemantics(
          label: '${_ar.appIconClassic}, ${_ar.appIconInUse}',
          isButton: true,
          hasSelectedState: true,
          isEnabled: true,
          hasEnabledState: true,
          hasTapAction: true,
        ),
      );
      handle.dispose();
    });
  });
}
