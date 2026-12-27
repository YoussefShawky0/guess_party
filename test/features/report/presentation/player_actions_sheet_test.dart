import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/report/domain/entities/report_category.dart';
import 'package:guess_party/features/report/presentation/widgets/player_actions_sheet.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/report_fakes.dart';

const _insults = 'Insults or hurtful words';

Widget _app(
  Widget home, {
  Locale locale = const Locale('en'),
  ThemeData? theme,
  double textScale = 1,
}) => RepositoryProvider<GameFeedback>.value(
  value: SilentGameFeedback(),
  child: MaterialApp(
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
    home: home,
  ),
);

/// A page with one button that opens the sheet.
Widget _opener(
  FakeReportRepository repository, {
  String name = 'Karim',
  Future<AppErrorCode?> Function()? onMute,
  VoidCallback? onBlocked,
  String? messageId,
}) => Scaffold(
  body: Builder(
    builder: (context) => TextButton(
      key: const Key('open'),
      onPressed: () => unawaited(
        showPlayerActionsSheet(
          context,
          target: (playerId: 'p-karim', name: name, avatarId: null),
          repository: repository,
          messageId: messageId,
          onMute: onMute ?? () async => null,
          onBlocked: onBlocked ?? () {},
        ),
      ),
      child: const Text('open'),
    ),
  ),
);

Future<void> _open(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('open')));
  await tester.pumpAndSettle();
}

VoidCallback? _sendHandler(WidgetTester tester) =>
    tester.widget<GameButton>(find.byKey(const Key('report-send'))).onPressed;

bool _checked(WidgetTester tester, String label) {
  final node = tester.getSemantics(
    find.ancestor(of: find.text(label), matching: find.byType(InkWell)).first,
  );
  // ignore: deprecated_member_use
  return node.hasFlag(SemanticsFlag.isChecked);
}

void main() {
  setUpAll(loadGameFonts);

  group('the three steps', () {
    testWidgets('the actions show the name and the four choices', (
      tester,
    ) async {
      await tester.pumpWidget(_app(_opener(FakeReportRepository())));
      await _open(tester);

      expect(find.textContaining('Karim'), findsOneWidget);
      expect(find.text('Mute messages'), findsOneWidget);
      expect(find.text('Send a report'), findsOneWidget);
      expect(find.text('Block'), findsOneWidget);
      expect(find.text('Close'), findsOneWidget);
    });

    testWidgets('nothing is preselected and send waits for a reason', (
      tester,
    ) async {
      final repository = FakeReportRepository();
      await tester.pumpWidget(_app(_opener(repository, messageId: 'm1')));
      final semantics = tester.ensureSemantics();
      await _open(tester);
      await tester.tap(find.text('Send a report'));
      await tester.pumpAndSettle();

      expect(find.text("What's the problem?"), findsOneWidget);
      expect(_sendHandler(tester), isNull);
      for (final label in [
        _insults,
        'Harassment or threats',
        'Inappropriate name',
        'Spam or ads',
        'Something else',
      ]) {
        expect(_checked(tester, label), isFalse, reason: label);
      }

      await tester.tap(find.text('Spam or ads'));
      await tester.pump();
      expect(_sendHandler(tester), isNotNull);
      expect(_checked(tester, 'Spam or ads'), isTrue);

      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();

      expect(repository.reports, [
        (playerId: 'p-karim', category: ReportCategory.spam, messageId: 'm1'),
      ]);
      expect(find.text('Report sent'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('a failed report keeps the choice, so a retry is one tap', (
      tester,
    ) async {
      final repository = FakeReportRepository()
        ..reportFailure = AppErrorCode.reportRateLimited;
      await tester.pumpWidget(_app(_opener(repository)));
      await _open(tester);
      await tester.tap(find.text('Send a report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_insults));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('report-problem')), findsOneWidget);
      expect(find.textContaining('try again a little later'), findsOneWidget);
      expect(find.text('Report sent'), findsNothing);
      expect(_sendHandler(tester), isNotNull);

      repository.reportFailure = null;
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();

      expect(repository.reports.map((r) => r.category), [
        ReportCategory.abuse,
        ReportCategory.abuse,
      ]);
      expect(find.text('Report sent'), findsOneWidget);
    });

    testWidgets('a server without the function never says it was sent', (
      tester,
    ) async {
      final repository = FakeReportRepository()
        ..reportFailure = AppErrorCode.featureUnavailable;
      await tester.pumpWidget(_app(_opener(repository)));
      await _open(tester);
      await tester.tap(find.text('Send a report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Something else'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();

      expect(find.text("This isn't available yet."), findsOneWidget);
      expect(find.text('Report sent'), findsNothing);
    });

    testWidgets('send is held while the report is on its way', (tester) async {
      final repository = FakeReportRepository()..gate = Completer<void>();
      await tester.pumpWidget(_app(_opener(repository)));
      await _open(tester);
      await tester.tap(find.text('Send a report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_insults));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pump();
      await tester.tap(
        find.byKey(const Key('report-send')),
        warnIfMissed: false,
      );
      await tester.pump();

      expect(repository.reports, hasLength(1));
      repository.gate!.complete();
      await tester.pumpAndSettle();
      expect(find.text('Report sent'), findsOneWidget);
    });

    testWidgets('after the report, block asks the server and tells the chat', (
      tester,
    ) async {
      final repository = FakeReportRepository();
      var blocked = 0;
      await tester.pumpWidget(
        _app(_opener(repository, onBlocked: () => blocked++)),
      );
      await _open(tester);
      await tester.tap(find.text('Send a report'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(_insults));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('report-block')));
      await tester.pumpAndSettle();

      expect(repository.blocks, ['p-karim']);
      expect(blocked, 1);
      expect(find.text('Report sent'), findsNothing);
      expect(find.textContaining('Blocked:'), findsOneWidget);
    });

    testWidgets('a failed block says so and tells the chat nothing', (
      tester,
    ) async {
      final repository = FakeReportRepository()
        ..blockFailure = AppErrorCode.featureUnavailable;
      var blocked = 0;
      await tester.pumpWidget(
        _app(_opener(repository, onBlocked: () => blocked++)),
      );
      await _open(tester);
      await tester.tap(find.text('Block'));
      await tester.pumpAndSettle();

      expect(blocked, 0);
      expect(find.text("This isn't available yet."), findsOneWidget);
      expect(find.text('Mute messages'), findsOneWidget);
    });

    testWidgets('mute ends the sheet; a failed mute stays and says why', (
      tester,
    ) async {
      var fails = true;
      await tester.pumpWidget(
        _app(
          _opener(
            FakeReportRepository(),
            onMute: () async => fails ? AppErrorCode.chatMuteFailed : null,
          ),
        ),
      );
      await _open(tester);
      await tester.tap(find.text('Mute messages'));
      await tester.pumpAndSettle();
      expect(find.text('Unable to update mute setting.'), findsOneWidget);

      fails = false;
      await tester.tap(find.text('Mute messages'));
      await tester.pumpAndSettle();
      expect(find.text('Mute messages'), findsNothing);
      expect(find.textContaining('Messages from'), findsOneWidget);
    });
  });

  group('a close in the middle of a call', () {
    for (final (label, dismiss)
        in <(String, Future<void> Function(WidgetTester))>[
          ('the scrim', (tester) => tester.tapAt(const Offset(10, 10))),
        ]) {
      testWidgets('$label does not let the answer pop the page under', (
        tester,
      ) async {
        final gate = Completer<AppErrorCode?>();
        await tester.pumpWidget(
          _app(_opener(FakeReportRepository(), onMute: () => gate.future)),
        );
        await _open(tester);
        await tester.tap(find.text('Mute messages'));
        await tester.pump();

        // While a call is on its way the Close button waits.
        expect(
          tester
              .widget<TextButton>(find.widgetWithText(TextButton, 'Close'))
              .onPressed,
          isNull,
        );

        await dismiss(tester);
        await tester.pump(const Duration(milliseconds: 100));
        // Mid-animation: the sheet is closing but still mounted.
        gate.complete(null);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('open')), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('Arabic copy', () {
    testWidgets('the titles are the agreed neutral ones, with the name apart', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(_opener(FakeReportRepository()), locale: const Locale('ar')),
      );
      await _open(tester);

      expect(find.text('كتم الرسايل'), findsOneWidget);
      expect(find.text('إرسال بلاغ'), findsOneWidget);
      expect(find.text('حظر'), findsOneWidget);

      await tester.tap(find.text('إرسال بلاغ'));
      await tester.pumpAndSettle();
      expect(find.text('إيه المشكلة؟'), findsOneWidget);
      // The name is its own line, not part of the sentence.
      expect(find.textContaining('Karim'), findsOneWidget);
      expect(find.textContaining('مع'), findsNothing);

      await tester.tap(find.text('حاجة تانية'));
      await tester.pump();
      await tester.tap(find.byKey(const Key('report-send')));
      await tester.pumpAndSettle();
      expect(find.text('وصلنا البلاغ'), findsOneWidget);
    });
  });

  group('the sheet and the round', () {
    testWidgets('leaving the page by navigation takes the sheet along', (
      tester,
    ) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => _opener(FakeReportRepository()),
          ),
          GoRoute(path: '/next', builder: (_, _) => const Text('voting')),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        RepositoryProvider<GameFeedback>.value(
          value: SilentGameFeedback(),
          child: MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.darkTheme,
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await _open(tester);
      expect(find.text('Mute messages'), findsOneWidget);

      router.go('/next');
      await tester.pumpAndSettle();

      expect(find.text('voting'), findsOneWidget);
      expect(find.text('Mute messages'), findsNothing);
    });
  });
}
