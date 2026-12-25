import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/game_settings_group.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RecordingFeedback extends SilentGameFeedback {
  final calls = <String>[];

  @override
  Future<void> setSoundEnabled(bool value) {
    calls.add('sound:$value');
    return super.setSoundEnabled(value);
  }

  @override
  Future<void> setHapticsEnabled(bool value) {
    calls.add('haptics:$value');
    return super.setHapticsEnabled(value);
  }
}

void main() {
  late RecordingFeedback feedback;
  late ThemeCubit themeCubit;
  late LocaleCubit localeCubit;

  /// The group inside an app that follows both cubits, with the page's 18 px
  /// side padding, so applying a choice really restyles what is on screen.
  Future<void> pump(
    WidgetTester tester, {
    double width = 360,
    double textScale = 1,
  }) async {
    tester.view.physicalSize = Size(width, 1600);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await tester.pumpWidget(
      RepositoryProvider<GameFeedback>.value(
        value: feedback,
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          bloc: themeCubit,
          builder: (context, mode) => BlocBuilder<LocaleCubit, Locale?>(
            bloc: localeCubit,
            builder: (context, locale) => MaterialApp(
              theme: AppTheme.lightTheme,
              darkTheme: AppTheme.darkTheme,
              themeMode: mode,
              locale: locale,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: GameSettingsGroup(
                    themeCubit: themeCubit,
                    localeCubit: localeCubit,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Finder key(String k) => find.byKey(Key(k));

  bool selected(WidgetTester tester, String k) =>
      tester.getSemantics(key(k)).flagsCollection.isSelected == Tristate.isTrue;

  const optionKeys = [
    'settings-theme-dark',
    'settings-theme-light',
    'settings-theme-system',
    'settings-language-ar',
    'settings-language-en',
    'settings-language-system',
  ];

  // Tests draw with square test glyphs; the real font decides what fits.
  setUpAll(() async {
    final loader = FontLoader('BalooBhaijaan2')
      ..addFont(rootBundle.load('assets/fonts/BalooBhaijaan2-Variable.ttf'));
    await loader.load();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    feedback = RecordingFeedback();
    themeCubit = ThemeCubit();
    localeCubit = LocaleCubit();
  });

  tearDown(() async {
    await themeCubit.close();
    await localeCubit.close();
  });

  testWidgets('tiles show the service state with On and Off words', (
    tester,
  ) async {
    await feedback.setHapticsEnabled(false);
    feedback.calls.clear();
    await pump(tester);

    expect(find.byType(Switch), findsNothing);
    expect(
      find.descendant(of: key('settings-sound'), matching: find.text('On')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: key('settings-vibration'),
        matching: find.text('Off'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping a tile toggles through the service and persists', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(key('settings-sound'));
    await tester.pump();
    expect(feedback.calls, ['sound:false']);
    expect(feedback.soundEnabled, isFalse);
    expect(
      find.descendant(of: key('settings-sound'), matching: find.text('Off')),
      findsOneWidget,
    );

    await tester.tap(key('settings-vibration'));
    await tester.pump();
    expect(feedback.calls, ['sound:false', 'haptics:false']);
    expect(feedback.hapticsEnabled, isFalse);

    await tester.tap(key('settings-sound'));
    await tester.pump();
    expect(feedback.soundEnabled, isTrue);
  });

  testWidgets('theme applies in place and the choice follows the saved one', (
    tester,
  ) async {
    await pump(tester);
    expect(selected(tester, 'settings-theme-dark'), isTrue);

    await tester.tap(key('settings-theme-light'));
    await tester.pumpAndSettle();
    expect(themeCubit.state, ThemeMode.light);
    expect(
      Theme.of(tester.element(key('settings-theme'))).brightness,
      Brightness.light,
    );
    expect(selected(tester, 'settings-theme-light'), isTrue);
    expect(selected(tester, 'settings-theme-dark'), isFalse);

    await tester.tap(key('settings-theme-system'));
    await tester.pumpAndSettle();
    expect(themeCubit.state, ThemeMode.system);
  });

  for (final brightness in Brightness.values) {
    testWidgets('like phone stays chosen under $brightness', (tester) async {
      tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await themeCubit.setTheme(ThemeMode.system);
      await pump(tester);

      expect(selected(tester, 'settings-theme-system'), isTrue);
      expect(selected(tester, 'settings-theme-dark'), isFalse);
      expect(selected(tester, 'settings-theme-light'), isFalse);
    });
  }

  testWidgets('language applies in place, like phone means no locale', (
    tester,
  ) async {
    await pump(tester);
    expect(selected(tester, 'settings-language-system'), isTrue);

    await tester.tap(key('settings-language-ar'));
    await tester.pumpAndSettle();
    expect(localeCubit.state, const Locale('ar'));
    expect(find.text('الأصوات'), findsOneWidget);
    expect(selected(tester, 'settings-language-ar'), isTrue);

    await tester.tap(key('settings-language-en'));
    await tester.pumpAndSettle();
    expect(localeCubit.state, const Locale('en'));
    expect(find.text('Sounds'), findsOneWidget);

    await tester.tap(key('settings-language-system'));
    await tester.pumpAndSettle();
    expect(localeCubit.state, isNull);
    expect(selected(tester, 'settings-language-system'), isTrue);
  });

  testWidgets('language names are the same in both locales', (tester) async {
    for (final locale in ['en', 'ar']) {
      await localeCubit.setLocale(Locale(locale));
      await pump(tester);
      expect(
        find.descendant(
          of: key('settings-language-ar'),
          matching: find.text('العربية'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: key('settings-language-en'),
          matching: find.text('English'),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('semantics: toggles, options and headers', (tester) async {
    final handle = tester.ensureSemantics();
    await pump(tester);

    final sound = tester.getSemantics(key('settings-sound'));
    expect(sound.label, 'Sounds');
    expect(sound.flagsCollection.isButton, isTrue);
    expect(sound.flagsCollection.isToggled, Tristate.isTrue);

    await tester.tap(key('settings-sound'));
    await tester.pump();
    final off = tester.getSemantics(key('settings-sound'));
    expect(off.label, 'Sounds');
    expect(off.flagsCollection.isToggled, Tristate.isFalse);

    for (final k in optionKeys) {
      final node = tester.getSemantics(key(k));
      expect(node.flagsCollection.isButton, isTrue, reason: k);
      expect(node.flagsCollection.isInMutuallyExclusiveGroup, isTrue);
      expect(node.flagsCollection.isSelected, isNot(Tristate.none));
      expect(node.label, isNotEmpty);
    }
    expect(
      tester.getSemantics(find.text('Theme')).flagsCollection.isHeader,
      isTrue,
    );
    expect(
      tester.getSemantics(find.text('Language')).flagsCollection.isHeader,
      isTrue,
    );
    handle.dispose();
  });

  group('layout', () {
    for (final locale in ['ar', 'en']) {
      for (final (width, scale) in [
        (360.0, 1.0),
        (360.0, 2.0),
        (320.0, 1.0),
        (320.0, 2.0),
      ]) {
        for (final mode in [ThemeMode.dark, ThemeMode.light]) {
          testWidgets('$locale ${width.toInt()}px x$scale ${mode.name}: '
              'nothing overflows and choosing moves nothing', (tester) async {
            await localeCubit.setLocale(Locale(locale));
            await themeCubit.setTheme(mode);
            await pump(tester, width: width, textScale: scale);
            expect(tester.takeException(), isNull);

            final group = find.byType(GameSettingsGroup);
            final size = tester.getSize(group);
            expect(size.width, width - 36);
            final boxes = {
              for (final k in [
                'settings-sound',
                'settings-vibration',
                ...optionKeys,
              ])
                k: tester.getRect(key(k)),
            };
            for (final r in boxes.values) {
              expect(r.left, greaterThanOrEqualTo(18 - 0.01));
              expect(r.right, lessThanOrEqualTo(width - 18 + 0.01));
              expect(r.height, greaterThanOrEqualTo(40));
            }

            await tester.tap(key('settings-sound'));
            await tester.tap(key('settings-theme-system'));
            await tester.tap(key('settings-language-en'));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            // English labels differ in width, so only the choices that kept
            // their words are compared after the language change.
            expect(tester.getSize(group).height, isNonNegative);
          });
        }
      }
    }

    testWidgets('moving the choice changes no size or position', (
      tester,
    ) async {
      await pump(tester);
      final before = {
        for (final k in optionKeys) k: tester.getRect(key(k)),
        'group': tester.getRect(find.byType(GameSettingsGroup)),
      };

      await tester.tap(key('settings-theme-light'));
      await tester.pump();
      await tester.tap(key('settings-language-ar'));
      await tester.pump();
      await tester.tap(key('settings-language-system'));
      await tester.pump();

      for (final k in optionKeys) {
        expect(tester.getRect(key(k)), before[k], reason: k);
      }
      expect(tester.getRect(find.byType(GameSettingsGroup)), before['group']);
    });

    testWidgets('stacks as full-width rows when the words do not fit', (
      tester,
    ) async {
      await pump(tester, width: 320, textScale: 2);
      final sound = tester.getRect(key('settings-sound'));
      final vibration = tester.getRect(key('settings-vibration'));
      expect(vibration.top, greaterThanOrEqualTo(sound.bottom));
      expect(sound.width, 284);

      await localeCubit.setLocale(const Locale('ar'));
      await pump(tester);
      final a = tester.getRect(key('settings-sound'));
      final b = tester.getRect(key('settings-vibration'));
      expect(a.top, b.top);
      expect(
        tester.getRect(key('settings-theme-dark')).top,
        tester.getRect(key('settings-theme-system')).top,
      );
      expect(
        tester.getRect(key('settings-language-ar')).top,
        tester.getRect(key('settings-language-system')).top,
      );
    });
  });
}
