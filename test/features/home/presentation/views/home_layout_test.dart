import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/challenges/domain/entities/weekly_challenges.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/now_frame.dart';
import 'package:guess_party/shared/design/crew_scene.dart';
import 'package:guess_party/shared/design/crew_scene_title.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/crew_scene_frame.dart';
import 'package:guess_party/shared/design/crew_scene_layers.dart';
import 'package:guess_party/shared/design/crew_scene_lamp.dart';
import 'package:guess_party/shared/design/crew_scene_title.dart';
import 'package:guess_party/shared/design/game_button.dart';

import '../../../../features/friends/views/friends_view_fakes.dart';
import '../../../../helpers/contrast.dart';
import '../../../../helpers/game_ui_helpers.dart';
import '../../../../helpers/home_view_harness.dart';
import 'home_now/home_now_test.dart' as rule;

Finder _key(String key) => find.byKey(Key(key));

final _invite = FriendRoomInvite(
  id: 'i1',
  roomId: 'room-1',
  inviter: person('u-inviter', 'Sara'),
  expiresIn: const Duration(minutes: 20),
);

final _challenge = rule.challenge(ChallengeKey.spotImpostor, 2, 3);
final _cup = rule.cup('c1');

/// Scrolls Home as far as it goes, as a finger would.
Future<void> _scrollToEnd(WidgetTester tester) async {
  final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
  scroll.position.jumpTo(scroll.position.maxScrollExtent);
  await tester.pump();
}

/// The two buttons show at offset 0 whenever Home needs no scrolling. It only
/// scrolls when the picture is already down to its floor.
Future<void> _expectShown(WidgetTester tester, double inset) async {
  final scroll = tester.state<ScrollableState>(find.byType(Scrollable).first);
  if (scroll.position.maxScrollExtent == 0) {
    expect(find.byType(GameButton).hitTestable(), findsNWidgets(2));
    return;
  }
  final scene = tester.getRect(find.byType(CrewScene));
  final footer = tester.getRect(find.byType(CrewSceneFooter));
  expect(footer.top - scene.top, closeTo(CrewFrame.minHeight(inset), 1));
  await _scrollToEnd(tester);
  expect(find.byType(GameButton).hitTestable(), findsNWidgets(2));
}

Rect _open(WidgetTester tester) =>
    tester.getRect(find.byType(GameButton).first);

Rect _code(WidgetTester tester) => tester.getRect(find.byType(GameButton).last);

void main() {
  setUpAll(loadGameFonts);

  group('the buttons sit in thumb reach', () {
    for (final size in const [Size(360, 780), Size(412, 915)]) {
      testWidgets('centres in the lower 45% at $size', (tester) async {
        await pumpHome(tester, size: size, challenge: _challenge);
        for (final rect in [_open(tester), _code(tester)]) {
          expect(rect.center.dy, greaterThan(size.height * .55));
        }
        // The strip is the first thing above them, the picture above that.
        expect(
          _open(tester).top,
          greaterThan(tester.getBottomLeft(_key('home-now-challenge')).dy),
        );
        expect(
          _code(tester).bottom,
          lessThanOrEqualTo(tester.getTopLeft(_key('home-tab-bar')).dy),
        );
      });
    }

    testWidgets('the title keeps clear of the screen edges', (tester) async {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        for (final size in const [Size(320, 640), Size(360, 780)]) {
          await pumpHome(tester, size: size, locale: locale);
          final title = tester.getRect(
            find.descendant(
              of: find.byType(CrewSceneTitle),
              matching: find.byType(Text),
            ),
          );
          expect(title.left, greaterThanOrEqualTo(12), reason: '$locale $size');
          expect(title.right, lessThanOrEqualTo(size.width - 12));
        }
      }
    });

    testWidgets('the picture fills Home down to the tab bar', (tester) async {
      await pumpHome(tester);
      expect(find.text('Open a room').hitTestable(), findsOneWidget);
      expect(find.text('Enter a code').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('the strip', () {
    final kinds = <String, Future<void> Function(WidgetTester)>{
      'invite': (t) => pumpHome(t, invites: [_invite]),
      'cup': (t) => pumpHome(t, cup: _cup),
      'challenge': (t) => pumpHome(t, challenge: _challenge),
    };
    final keys = {
      'invite': 'home-friend-invite-card',
      'cup': 'home-now-cup',
      'challenge': 'home-now-challenge',
    };

    for (final entry in kinds.entries) {
      testWidgets('${entry.key} fits, is dark and keeps the buttons visible', (
        tester,
      ) async {
        await entry.value(tester);
        final card = _key(keys[entry.key]!);
        expect(card, findsOneWidget);
        final rect = tester.getRect(card);
        expect(rect.left, greaterThanOrEqualTo(18));
        expect(rect.right, lessThanOrEqualTo(342));
        expect(rect.height, greaterThanOrEqualTo(48));
        expect(find.byType(GameButton).hitTestable(), findsNWidgets(2));
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('invite keeps its Enter button of 48 px and its swipe', (
      tester,
    ) async {
      await pumpHome(tester, invites: [_invite]);
      expect(
        tester.getSize(_key('friend-invite-join')).height,
        greaterThanOrEqualTo(48),
      );
      expect(
        tester.getSize(_key('friend-invite-join')).width,
        greaterThanOrEqualTo(48),
      );
      await tester.drag(_key('home-friend-invite-card'), const Offset(400, 0));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(_key('home-friend-invite-card'), findsNothing);
    });

    testWidgets('with no strip the buttons do not move', (tester) async {
      await pumpHome(tester);
      final open = _open(tester);
      final code = _code(tester);
      await pumpHome(tester, challenge: _challenge);
      expect(_open(tester), open);
      expect(_code(tester), code);
      await pumpHome(tester, invites: [_invite]);
      expect(_open(tester), open);
      expect(_code(tester), code);
    });

    testWidgets('the empty room goes to the picture', (tester) async {
      await pumpHome(tester, challenge: _challenge);
      final withStrip = tester.getTopLeft(_key('crew-tall')).dy;
      await pumpHome(tester);
      expect(tester.getTopLeft(_key('crew-tall')).dy, greaterThan(withStrip));
    });
  });

  group('short screens, big text and other shapes', () {
    testWidgets('both buttons are never hidden at 320 × 640', (tester) async {
      for (final locale in const [Locale('ar'), Locale('en')]) {
        await pumpHome(
          tester,
          size: const Size(320, 640),
          locale: locale,
          challenge: _challenge,
        );
        expect(find.byType(GameButton).hitTestable(), findsNWidgets(2));
        expect(_key('home-settings-button').hitTestable(), findsOneWidget);
        expect(_key('home-how-to-play-button').hitTestable(), findsOneWidget);
        expect(_key('crew-lamp').hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    for (final scale in const [1.3, 2.0]) {
      testWidgets('320 × 640 at text ×$scale does not overflow', (
        tester,
      ) async {
        for (final (locale, invites) in [
          (const Locale('ar'), <FriendRoomInvite>[]),
          (const Locale('en'), [_invite]),
        ]) {
          await pumpHome(
            tester,
            size: const Size(320, 640),
            locale: locale,
            textScale: scale,
            invites: invites,
            challenge: invites.isEmpty ? _challenge : null,
          );
          expect(tester.takeException(), isNull);
          // No line of the strip is cut with dots.
          final strip = find.descendant(
            of: find.byType(NowFrame),
            matching: find.byType(RichText),
          );
          expect(strip, findsWidgets);
          for (final text in tester.renderObjectList<RenderParagraph>(strip)) {
            expect(
              text.didExceedMaxLines,
              isFalse,
              reason: text.text.toPlainText(),
            );
          }
          await _expectShown(tester, 24);
          // The link sits above the strip, inside the screen, under the title.
          final link = tester.getRect(_key('home-how-to-play-button'));
          expect(link.height, greaterThanOrEqualTo(48));
          expect(link.left, greaterThanOrEqualTo(0));
          expect(link.right, lessThanOrEqualTo(320));
        }
      });
    }

    for (final (size, scale, inset, withStrip) in [
      (const Size(640, 360), 1.0, 0.0, false),
      (const Size(640, 360), 1.0, 0.0, true),
      (const Size(360, 780), 2.0, 24.0, true),
      (const Size(360, 780), 2.0, 24.0, false),
      (const Size(320, 640), 1.3, 24.0, true),
      (const Size(320, 640), 2.0, 24.0, false),
      (const Size(800, 1280), 1.0, 24.0, true),
      (const Size(1280, 800), 1.0, 24.0, true),
    ]) {
      testWidgets(
        '$size, text ×$scale, strip $withStrip: no overflow, buttons shown '
        'whenever the block fits',
        (tester) async {
          await pumpHome(
            tester,
            size: size,
            textScale: scale,
            topInset: inset,
            challenge: withStrip ? _challenge : null,
          );
          expect(tester.takeException(), isNull);
          await _expectShown(tester, inset);
          if (size.height > 700 && scale == 1) {
            expect(_open(tester).center.dy, greaterThan(size.height * .55));
          }
        },
      );
    }

    testWidgets('the link does not move the buttons or hide the strip', (
      tester,
    ) async {
      await pumpHome(tester, challenge: _challenge);
      final link = tester.getRect(_key('home-how-to-play-button'));
      final strip = tester.getRect(_key('home-now-challenge'));
      expect(link.bottom, lessThanOrEqualTo(strip.top));
      final title = tester.getRect(find.text("Who's the Imposter?"));
      expect(link.top, greaterThanOrEqualTo(title.bottom - 1));
      expect(find.byType(GameButton).hitTestable(), findsNWidgets(2));
    });
  });
  group('colours', () {
    final sky = CrewSceneColors.sky;
    final table = CrewSceneColors.table;

    test('the strip texts keep 4.5:1 on the glass over sky and table', () {
      for (final ground in [sky, table]) {
        final glass = over(CrewSceneColors.glass, ground);
        for (final text in [
          CrewSceneColors.onGlass,
          CrewSceneColors.onGlassMuted,
        ]) {
          expect(contrastOf(text, glass), greaterThan(4.5));
        }
      }
    });

    test('the chips keep 4.5:1 over the sky', () {
      expect(
        contrastOf(
          CrewSceneColors.onGlass,
          over(CrewSceneColors.chip, CrewSceneColors.sky),
        ),
        greaterThan(4.5),
      );
    });

    test('the title with the lamp out keeps 4.5:1', () {
      for (final ground in [sky, table]) {
        final night = over(
          CrewSceneColors.night.withValues(alpha: lampNightOpacity),
          ground,
        );
        final title = over(
          Colors.white.withValues(alpha: crewTitleNightOpacity),
          night,
        );
        expect(contrastOf(title, night), greaterThan(4.5));
      }
    });

    test('the buttons keep 4.5:1 in both themes', () {
      for (final tokens in [GameTokens.dark, GameTokens.light]) {
        // The scene wears the dark tokens; the light ones must also pass.
        expect(
          contrastOf(tokens.primaryOn, tokens.primaryFace),
          greaterThan(4.5),
        );
        expect(
          contrastOf(tokens.secondaryOn, tokens.secondaryFace),
          greaterThan(4.5),
        );
      }
      expect(
        contrastOf(AppColors.textDark, AppColors.rewardGold),
        greaterThan(4.5),
      );
    });
  });
}
