import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/room/presentation/views/widgets/local_players_input.dart';
import 'package:guess_party/l10n/app_localizations.dart';

void main() {
  testWidgets('pre-fills initialNames and reports them once', (tester) async {
    final reports = <List<String>>[];
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: LocalPlayersInput(
              maxPlayers: 4,
              initialNames: const ['Host', 'Ann', 'Bob'],
              onPlayersChanged: reports.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Ann'), findsOneWidget);
    expect(reports, [
      ['Host', 'Ann', 'Bob'],
    ]);
  });

  Future<void> pumpInput(
    WidgetTester tester, {
    List<String> initialNames = const [],
    List<String?> initialAvatarIds = const [],
    required List<List<String>> names,
    required List<List<String>> avatars,
  }) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: SingleChildScrollView(
            child: LocalPlayersInput(
              maxPlayers: 4,
              initialNames: initialNames,
              initialAvatarIds: initialAvatarIds,
              onPlayersChanged: names.add,
              onAvatarsChanged: avatars.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('rows start with distinct default avatars', (tester) async {
    final names = <List<String>>[];
    final avatars = <List<String>>[];
    await pumpInput(
      tester,
      initialNames: const ['Host', 'Ann', 'Bob', 'Cy'],
      names: names,
      avatars: avatars,
    );

    expect(avatars.last, ['a01', 'a08', 'a15', 'a22']);
    expect(avatars.last.toSet(), hasLength(4));
  });

  testWidgets('initial avatars are kept and reported with the names', (
    tester,
  ) async {
    final names = <List<String>>[];
    final avatars = <List<String>>[];
    await pumpInput(
      tester,
      initialNames: const ['Host', 'Ann', 'Bob', 'Cy'],
      initialAvatarIds: const ['a20', null, 'bogus', 'a03'],
      names: names,
      avatars: avatars,
    );

    expect(names.last, ['Host', 'Ann', 'Bob', 'Cy']);
    // null and unknown ids fall back to the row default.
    expect(avatars.last, ['a20', 'a08', 'a15', 'a03']);
  });

  testWidgets('a picked avatar stays with its row; empty rows are dropped', (
    tester,
  ) async {
    final names = <List<String>>[];
    final avatars = <List<String>>[];
    await pumpInput(
      tester,
      initialNames: const ['Host', '', 'Bob', ''],
      names: names,
      avatars: avatars,
    );
    expect(names.last, ['Host', 'Bob']);
    expect(avatars.last, ['a01', 'a15']);

    // Pick a new avatar for the third row (Bob).
    await tester.tap(find.byKey(const Key('local-avatar-2')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('avatar-option-a24')));
    await tester.pumpAndSettle();

    expect(names.last, ['Host', 'Bob']);
    expect(avatars.last, ['a01', 'a24']);

    // Filling the empty second row adds it in order with its own default.
    await tester.enterText(find.byType(TextField).at(1), 'Ann');
    await tester.pump();
    expect(names.last, ['Host', 'Ann', 'Bob']);
    expect(avatars.last, ['a01', 'a08', 'a24']);
  });
}
