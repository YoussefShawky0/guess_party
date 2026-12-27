import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/services/game_feedback.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/report/presentation/widgets/player_actions_sheet.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../helpers/game_ui_helpers.dart';
import '../../../helpers/report_fakes.dart';

/// Not a test of behaviour: it draws the real sheet in its three states, in
/// Arabic at 390x844, into `build/report-built.png`, to compare with the
/// approved drawing. Run it with `REPORT_SHEET=1`.
const _crew = [
  ('02', 'شوقي', 'إنت'),
  ('14', 'يارا', 'جاهزة'),
  ('28', 'كريم', 'جاهز'),
  ('37', 'منى', 'لسه'),
];

Widget _room() => Container(
  color: const Color(0xFF081629),
  padding: const EdgeInsets.fromLTRB(18, 40, 18, 0),
  child: Column(
    children: [
      const Text(
        'الأوضة',
        style: TextStyle(
          fontFamily: 'BalooBhaijaan2',
          fontSize: 21,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
      for (final (index, (face, name, state)) in _crew.indexed)
        Container(
          margin: const EdgeInsets.only(top: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF112D4E),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            spacing: 14,
            children: [
              PlayerAvatar(name: name, size: 46, avatarId: 'a$face'),
              Expanded(
                child: Text(
                  '$name\n$state',
                  style: const TextStyle(
                    fontFamily: 'BalooBhaijaan2',
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
              ),
              if (index > 0)
                // Three dots, drawn: the test has no icon font.
                CircleAvatar(
                  radius: 22,
                  backgroundColor: const Color(0xFF1C4D8D),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 3,
                    children: [
                      for (var i = 0; i < 3; i++)
                        const CircleAvatar(
                          radius: 2,
                          backgroundColor: Colors.white,
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
    ],
  ),
);

void main() {
  setUpAll(loadGameFonts);

  testWidgets('draws the three states', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final shots = <ui.Image>[];
    for (final step in [1, 2, 3]) {
      final boundary = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: boundary,
          child: RepositoryProvider<GameFeedback>.value(
            value: SilentGameFeedback(),
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.darkTheme,
              locale: const Locale('ar'),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Builder(
                  builder: (context) => Stack(
                    children: [
                      _room(),
                      Positioned(
                        left: 0,
                        top: 0,
                        child: SizedBox(
                          width: 1,
                          height: 1,
                          child: GestureDetector(
                            key: const Key('open'),
                            onTap: () => unawaited(
                              showPlayerActionsSheet(
                                context,
                                target: (
                                  playerId: 'p3',
                                  name: 'كريم',
                                  avatarId: 'a28',
                                ),
                                repository: FakeReportRepository(),
                                onMute: () async => null,
                                onBlocked: () {},
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final context = tester.element(find.byType(Scaffold));
      await tester.runAsync(() async {
        for (final face in ['a02', 'a14', 'a28', 'a37']) {
          await precacheImage(
            AssetImage(AvatarCatalog.assetFor(face)),
            context,
          );
        }
        for (final path in [
          'assets/images/crew/round_calm.png',
          'assets/icons/feature/sound.png',
          'assets/icons/feature/flag.png',
          'assets/icons/feature/shield.png',
        ]) {
          await precacheImage(AssetImage(path), context);
        }
      });
      await tester.tap(find.byKey(const Key('open')));
      await tester.pumpAndSettle();
      if (step >= 2) {
        await tester.tap(find.text('إرسال بلاغ'));
        await tester.pumpAndSettle();
      }
      if (step == 3) {
        await tester.tap(find.text('حاجة تانية'));
        await tester.pump();
        await tester.tap(find.byKey(const Key('report-send')));
        await tester.pumpAndSettle();
      }
      expect(tester.takeException(), isNull);

      await tester.runAsync(() async {
        final render =
            boundary.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        shots.add(await render.toImage());
      });
    }

    await tester.runAsync(() async {
      const gap = 26.0;
      const margin = 26.0;
      final width = margin * 2 + 3 * 390 + 2 * gap;
      final height = margin * 2 + 844;
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawRect(
        Rect.fromLTWH(0, 0, width, height),
        Paint()..color = const Color(0xFFDFE5EE),
      );
      // Like the drawing: step 1 on the right.
      for (final (index, shot) in shots.reversed.indexed) {
        final left = margin + index * (390 + gap);
        final rect = Rect.fromLTWH(left, margin, 390, 844);
        canvas.save();
        canvas.clipRRect(
          RRect.fromRectAndRadius(rect, const Radius.circular(34)),
        );
        canvas.drawImage(shot, Offset(left, margin), Paint());
        canvas.restore();
      }
      final sheet = await recorder.endRecording().toImage(
        width.toInt(),
        height.toInt(),
      );
      final bytes = await sheet.toByteData(format: ui.ImageByteFormat.png);
      final file = File('build/report-built.png');
      file.parent.createSync(recursive: true);
      file.writeAsBytesSync(bytes!.buffer.asUint8List());
      sheet.dispose();
      for (final shot in shots) {
        shot.dispose();
      }
    });
  }, skip: Platform.environment['REPORT_SHEET'] == null);
}
