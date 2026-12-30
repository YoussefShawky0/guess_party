import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';
import 'package:guess_party/features/home/presentation/views/widgets/profile/profile_case_board.dart';
import 'package:guess_party/features/home/presentation/views/widgets/profile/profile_stage.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/player_avatar.dart';

import '../../../../helpers/game_ui_helpers.dart';

final _avatar = find.byKey(const Key('profile-avatar-edit'));
final _code = find.byKey(const Key('profile-friend-code'));
final _pill = find.byKey(const Key('profile-code-shape'));

void main() {
  setUpAll(loadGameFonts);

  for (final locale in ['ar', 'en']) {
    testWidgets('approved 390 geometry and light status icons ($locale)', (
      tester,
    ) async {
      _viewport(tester, 390, status: 24);
      await tester.pumpWidget(_app(_stage('شوقي'), locale));
      await tester.pumpAndSettle();

      final status = tester.binding.renderViews.single.debugLayer!
          .find<SystemUiOverlayStyle>(const Offset(195, 12));
      expect(status?.statusBarIconBrightness, Brightness.light);
      expect(tester.getSize(find.byType(ProfileStage)), const Size(390, 324));
      expect(tester.getRect(_avatar), const Rect.fromLTWH(141, 62, 108, 108));
      expect(tester.getSize(find.byType(PlayerAvatar)), const Size.square(100));
      final name = tester.getRect(find.text('شوقي'));
      expect(name.top, 176);
      expect(name.height, 40);
      expect(name.center.dx, 195);
      final pill = tester.getRect(_pill);
      expect(pill.top, 220);
      expect(pill.height, 30);
      expect(pill.center.dx, 195);
      expect(tester.getSize(_code).height, 44);
    });
  }

  for (final width in [320.0, 390.0]) {
    testWidgets('keeps an unbroken Arabic name on one line at $width', (
      tester,
    ) async {
      const name = 'عبدالرحمنمحمدعبدالله';
      _viewport(tester, width);
      await tester.pumpWidget(_app(_stage(name), 'ar'));

      final label = find.text(name);
      final text = tester.widget<Text>(label);
      expect(text.maxLines, 1);
      expect(text.textSpan!.toPlainText(includeSemanticsLabels: false), name);
      final paragraph = tester.renderObject<RenderParagraph>(label);
      expect(
        paragraph.getBoxesForSelection(
          TextSelection(baseOffset: name.length - 1, extentOffset: name.length),
        ),
        isNotEmpty,
      );
      for (final photo in _photos(tester)) {
        expect(tester.getRect(label).top, greaterThan(photo.bottom));
      }
    });
  }

  testWidgets('only the gold name has a silent ink stroke', (tester) async {
    const name = 'شوقي';
    const ink = Color(0xFF0B1622);
    _viewport(tester, 390);
    await tester.pumpWidget(_app(_stage(name, color: NameColor.gold), 'ar'));

    final label = find.text(name);
    final outline = find.byWidgetPredicate(
      (widget) =>
          widget is RichText &&
          widget.text.toPlainText() == name &&
          widget.text.style?.foreground != null,
    );
    expect(label, findsOneWidget);
    expect(find.bySemanticsLabel(name), findsOneWidget);
    expect(outline, findsOneWidget);
    final paint = tester.widget<RichText>(outline).text.style!.foreground!;
    expect(paint.color.toARGB32(), ink.toARGB32());
    expect(paint.style, PaintingStyle.stroke);
    expect(paint.strokeWidth, 5);
    expect(paint.strokeJoin, StrokeJoin.round);
    expect(tester.getRect(outline), tester.getRect(label));
    expect(tester.widget<Text>(label).style!.color, NameColor.gold.on(ink));

    await tester.pumpWidget(_app(_stage(name), 'ar'));
    expect(outline, findsNothing);
    expect(tester.widget<Text>(label).style!.color, Colors.white);
  });

  for (final width in [320.0, 360.0, 390.0]) {
    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 2.0]) {
        for (final hasCode in [true, false]) {
          testWidgets(
            'framed stage at $width, $locale, scale $scale, code $hasCode',
            (tester) async {
              _viewport(tester, width);
              final name = locale == 'ar'
                  ? 'عبدالرحمنمحمدعبدالله'
                  : 'MaximilianBlackstone';
              const frame = FrameId.royal;
              await tester.pumpWidget(
                _app(
                  _stage(name, frame: frame, code: hasCode ? 'ABCD2345' : null),
                  locale,
                  scale: scale,
                ),
              );
              await tester.pumpAndSettle();
              expect(tester.takeException(), isNull);
              expect(_code, hasCode ? findsOneWidget : findsNothing);
              final avatar = tester
                  .getRect(_avatar)
                  .inflate(PlayerAvatar.roomFor(100, frame));
              final nameRect = tester.getRect(find.text(name));
              final stage = tester.getRect(find.byType(ProfileStage));
              final parts = [
                avatar,
                nameRect,
                if (hasCode) tester.getRect(_code),
              ];
              expect(avatar.overlaps(nameRect), isFalse);
              for (final rect in parts) {
                expect(stage.intersect(rect), rect);
                for (final photo in _photos(tester)) {
                  expect(
                    rect.overlaps(photo),
                    isFalse,
                    reason: '$rect intersects $photo',
                  );
                }
              }
            },
          );
        }
      }
    }
  }

  for (final locale in ['ar', 'en']) {
    testWidgets(
      'pushed stage leaves back clear and keeps both taps ($locale)',
      (tester) async {
        _viewport(tester, 390, status: 47);
        var edits = 0;
        Object? clipboard;
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(SystemChannels.platform, (
          call,
        ) async {
          if (call.method == 'Clipboard.setData') clipboard = call.arguments;
          return null;
        });
        addTearDown(
          () =>
              messenger.setMockMethodCallHandler(SystemChannels.platform, null),
        );
        await tester.pumpWidget(
          _app(
            Builder(
              builder: (context) => TextButton(
                onPressed: () => Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) =>
                        Scaffold(body: _stage('Sam', onEdit: () => edits++)),
                  ),
                ),
                child: const Text('Open'),
              ),
            ),
            locale,
          ),
        );
        await tester.tap(find.text('Open'));
        await tester.pumpAndSettle();

        final back = find.byType(BackButton);
        expect(
          tester.getRect(back),
          Rect.fromLTWH(locale == 'ar' ? 338 : 4, 51, 48, 48),
        );
        for (final photo in _photos(tester)) {
          expect(tester.getRect(back).overlaps(photo), isFalse);
        }
        await tester.tap(_avatar);
        expect(edits, 1);
        await tester.tapAt(
          tester.getTopLeft(_code) + Offset(tester.getSize(_code).width / 2, 2),
        );
        await tester.pump();
        expect(clipboard, {'text': 'ABCD-2345'});
        await tester.tap(back);
        await tester.pumpAndSettle();
        expect(find.text('Open'), findsOneWidget);
      },
    );
  }

  testWidgets('800-wide stage centres the unchanged 390 composition', (
    tester,
  ) async {
    _viewport(tester, 390);
    await tester.pumpWidget(_app(_stage('Sam'), 'en'));
    await tester.pumpAndSettle();
    final photos = _photos(tester).toList();

    _viewport(tester, 800);
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(ProfileCaseBoard)), const Size(800, 300));
    expect(tester.getRect(_avatar), const Rect.fromLTWH(346, 38, 108, 108));
    expect(tester.getCenter(find.text('Sam')).dx, 400);
    expect(tester.getCenter(_pill).dx, 400);
    for (final (index, actual) in _photos(tester).indexed) {
      final expected = photos[index].shift(const Offset(205, 0));
      expect(actual.left, closeTo(expected.left, 1e-8));
      expect(actual.top, closeTo(expected.top, 1e-8));
      expect(actual.right, closeTo(expected.right, 1e-8));
      expect(actual.bottom, closeTo(expected.bottom, 1e-8));
    }
  });
}

Iterable<Rect> _photos(WidgetTester tester) => tester
    .widget<ProfileCaseBoard>(find.byType(ProfileCaseBoard))
    .geometry
    .photoBounds;

void _viewport(WidgetTester tester, double width, {double status = 0}) {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = Size(width, 900);
  tester.view.padding = FakeViewPadding(top: status);
  addTearDown(tester.view.reset);
}

Widget _app(Widget child, String locale, {double scale = 1}) => MaterialApp(
  locale: Locale(locale),
  theme: AppTheme.lightTheme,
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: Scaffold(body: child),
);

Widget _stage(
  String name, {
  FrameId frame = FrameId.plain,
  NameColor color = NameColor.none,
  String? code = 'ABCD2345',
  VoidCallback? onEdit,
}) => SingleChildScrollView(
  child: ProfileStage(
    userInfo: UserInfo(
      id: 'player',
      username: name,
      isAnonymous: false,
      email: 'sam@example.com',
      isLegacyAccount: false,
      avatarId: 'a07',
    ),
    friendCode: code,
    frameId: frame,
    nameColor: color,
    onEditAvatar: onEdit ?? () {},
  ),
);
