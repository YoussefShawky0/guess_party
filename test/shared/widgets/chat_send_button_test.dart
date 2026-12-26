import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/chat/presentation/widgets/chat_send_button.dart';
import 'package:guess_party/l10n/app_localizations.dart';

void main() {
  testWidgets(
    'the paper plane flips exactly in Arabic and draws all three pieces',
    (tester) async {
      final plane = find.byKey(const Key('chat-paper-plane'));
      Transform transform() => tester.widget<Transform>(
        find.ancestor(of: plane, matching: find.byType(Transform)).first,
      );
      await tester.pumpWidget(_app(const Locale('en')));
      expect(transform().transform.entry(0, 0), 1);
      expect(tester.getSize(plane), const Size(40, 36));
      final painter = tester.widget<CustomPaint>(plane).painter!;
      final palette = await tester.runAsync(() async {
        final recorder = ui.PictureRecorder();
        painter.paint(Canvas(recorder), const Size(160, 144));
        final picture = recorder.endRecording();
        final image = await picture.toImage(160, 144);
        final bytes = (await image.toByteData())!;
        final colors = {
          for (var i = 0; i < bytes.lengthInBytes; i += 4) bytes.getUint32(i),
        };
        image.dispose();
        picture.dispose();
        return colors;
      });
      int rgba(Color color) {
        final argb = color.toARGB32();
        return ((argb << 8) & 0xffffffff) | (argb >>> 24);
      }

      expect(
        palette,
        containsAll([
          rgba(AppColors.talkPlanePaper),
          rgba(AppColors.textMuted),
          rgba(AppColors.rewardGold),
          rgba(AppColors.talkPlaneOutline),
        ]),
      );

      await tester.pumpWidget(_app(const Locale('ar')));
      expect(transform().transform.entry(0, 0), -1);
      expect(transform().transform.entry(1, 1), 1);
    },
  );

  testWidgets('the sending spinner stays still with reduced motion enabled', (
    tester,
  ) async {
    await tester.pumpWidget(_app(const Locale('en'), sending: true));
    final spinner = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(spinner.value, isNotNull);
    expect(
      tester.widget<IconButton>(find.byType(IconButton)).onPressed,
      isNull,
    );
  });
}

Widget _app(Locale locale, {bool sending = false}) => MaterialApp(
  locale: locale,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Builder(
    builder: (context) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: true),
      child: Scaffold(
        body: Center(
          child: ChatSendButton(sending: sending, onSend: () {}),
        ),
      ),
    ),
  ),
);
