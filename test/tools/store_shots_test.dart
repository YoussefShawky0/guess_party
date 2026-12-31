import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/features/home/domain/entities/user_info.dart';

import '../features/room/presentation/views/create_room_test_support.dart';
import '../helpers/home_view_harness.dart';
import 'shots_story.dart';
import 'theme_gallery_support.dart';

/// Not a test of behaviour: it draws the real screens of ONE round, in the
/// light theme, as raw material for the Google Play pictures: 1170x2532
/// (390x844 logical at pixel ratio 3) into `build/store-shots/<lang>/<name>.png`.
/// Run it with `STORE_SHOTS=ar` or `STORE_SHOTS=en`; any other value skips it.
///
/// The round (see `shots_story.dart`): five friends play "The Pyramids"
/// (places); Karim is the imposter and the group catches him.

final String? _lang = Platform.environment['STORE_SHOTS'];
final bool _enabled = _lang == 'ar' || _lang == 'en';

void main() {
  group('store shots', skip: !_enabled, () {
    setUpAll(() async {
      shotsLang = _lang!;
      shotsRoot = 'build/store-shots';
      galleryLocale = Locale(_lang!);
      await loadGalleryAssets(scale: 3);
    });

    testWidgets('imposter_card', (tester) async {
      await roleCard(tester, index: 2, stage: RoleCardStage.open);
      await shot(tester, 'imposter_card');
    });

    testWidgets('word_card', (tester) async {
      await roleCard(tester, index: 1, stage: RoleCardStage.open);
      await shot(tester, 'word_card');
    });

    testWidgets('pass_phone', (tester) async {
      await roleCard(tester, index: 1, stage: RoleCardStage.pass);
      await shot(tester, 'pass_phone');
    });

    testWidgets('hints', (tester) async {
      await hintsScreen(tester);
      await shot(tester, 'hints');
    });

    testWidgets('vote', (tester) async {
      await voteScreen(tester);
      await shot(tester, 'vote');
    });

    testWidgets('result', (tester) async {
      await resultScreen(tester);
      await shot(tester, 'result');
    });

    testWidgets('podium', (tester) async {
      await podiumScreen(tester);
      await shot(tester, 'podium', wait: const Duration(seconds: 2));
    });

    testWidgets('waiting_room', (tester) async {
      await waitingRoomScreen(tester);
      await shot(tester, 'waiting_room', wait: const Duration(seconds: 1));
    });

    testWidgets('categories', (tester) async {
      await pumpCreateRoom(
        tester,
        locale: galleryLocale,
        theme: galleryTheme(true),
        size: galleryPhone,
        username: shotNames[0],
      );
      shotView(tester);
      await tester.pump(const Duration(milliseconds: 500));
      await openAllCategories(tester);
      await shot(tester, 'categories');
    });

    testWidgets('home', (tester) async {
      await pumpHome(
        tester,
        size: galleryPhone,
        topInset: galleryInsets.top,
        locale: galleryLocale,
        light: true,
        user: UserInfo(
          id: 'u0',
          username: shotNames[0],
          isAnonymous: false,
          email: null,
          isLegacyAccount: false,
          avatarId: shotFaces[0],
        ),
      );
      shotView(tester);
      await shot(tester, 'home', wait: const Duration(milliseconds: 200));
    });
  });
}
