import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/rewards/presentation/cubit/rewards_cubit.dart';
import 'package:guess_party/l10n/app_localizations_en.dart';
import 'package:guess_party/shared/design/frame_id.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/game_ui_helpers.dart';
import '../../helpers/home_view_harness.dart';
import '../../helpers/rewards_fakes.dart';

final _en = AppLocalizationsEn();

const _use = Key('reward-celebration-use');
const _later = Key('reward-celebration-later');

/// One closing sheet and the next one need a few frames each: the next one is
/// shown after the frame in which the first is gone.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 3; i++) {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }
}

Future<void> _finish(WidgetTester tester, RewardsCubit cubit) async {
  await tester.pumpWidget(const SizedBox());
  await tester.runAsync(cubit.close);
}

final _flameExpires = rewardsNow.add(const Duration(days: 15));

void main() {
  setUpAll(loadGameFonts);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('a reward just earned', () {
    testWidgets('is shown once on Home, and "later" closes it for good', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(laurel: true),
      );
      final cubit = await loadedRewards(repo);
      await pumpHome(tester, rewards: cubit);
      await _settle(tester);

      expect(find.byKey(_use), findsOneWidget);
      expect(find.text('You earned Golden laurel'), findsOneWidget);
      expect(find.text(_en.framesEarnedLaurel), findsOneWidget);
      final face = tester.widget<PlayerAvatar>(
        find.byKey(const Key('reward-celebration-avatar')),
      );
      expect(face.frameId, FrameId.laurel);

      await tester.tap(find.byKey(_later));
      await _settle(tester);
      expect(find.byKey(_use), findsNothing);
      expect(repo.frames, isEmpty);
      expect(cubit.state.celebrations, isEmpty);

      // Reading the rewards again does not bring it back.
      await tester.runAsync(cubit.refresh);
      await _settle(tester);
      expect(find.byKey(_use), findsNothing);
      await _finish(tester, cubit);
    });

    testWidgets('"use it" chooses the frame', (tester) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(laurel: true),
      );
      final cubit = await loadedRewards(repo);
      await pumpHome(tester, rewards: cubit);
      await _settle(tester);

      repo.save = () async =>
          Right(rewardsSnapshot(frame: FrameId.laurel, laurel: true));
      await tester.tap(find.byKey(_use));
      await _settle(tester);

      expect(repo.frames, [FrameId.laurel]);
      expect(find.byKey(_use), findsNothing);
      expect(cubit.state.snapshot?.frameId, FrameId.laurel);
      await _finish(tester, cubit);
    });

    testWidgets('several at once come one after the other', (tester) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(laurel: true, moon: true),
      );
      final cubit = await loadedRewards(repo);
      await pumpHome(tester, rewards: cubit);
      await _settle(tester);

      expect(find.text('You earned Golden laurel'), findsOneWidget);
      await tester.tap(find.byKey(_later));
      await _settle(tester);
      expect(find.text('You earned Night moon'), findsOneWidget);
      expect(find.text(_en.framesEarnedMoon), findsOneWidget);
      await tester.tap(find.byKey(_later));
      await _settle(tester);
      expect(find.byKey(_use), findsNothing);
      expect(cubit.state.celebrations, isEmpty);
      await _finish(tester, cubit);
    });

    testWidgets('the flame picture is used through the flame switch', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(flameExpires: _flameExpires),
      );
      final cubit = await loadedRewards(repo);
      await pumpHome(tester, rewards: cubit);
      await _settle(tester);

      expect(find.text(_en.framesFlameEarnedTitle), findsOneWidget);
      expect(find.text(_en.framesFlameUse), findsOneWidget);
      repo.save = () async => Right(
        rewardsSnapshot(flameExpires: _flameExpires, flameEquipped: true),
      );
      await tester.tap(find.byKey(_use));
      await _settle(tester);
      expect(repo.flames, [true]);
      expect(repo.frames, isEmpty);
      await _finish(tester, cubit);
    });

    testWidgets('waits while a page is over Home and shows when it is back', (
      tester,
    ) async {
      final repo = FakeRewardsRepository.answering(rewardsSnapshot());
      final cubit = await loadedRewards(repo);
      final router = await pumpHome(tester, rewards: cubit);
      expect(find.byKey(_use), findsNothing);

      // A game or room is on top when the reward arrives.
      unawaited(router.push<void>(AppRoutes.createRoom));
      await _settle(tester);
      repo.read = () async => Right(rewardsSnapshot(laurel: true));
      await tester.runAsync(cubit.refresh);
      await _settle(tester);
      expect(cubit.state.celebrations, isNotEmpty);
      expect(find.byKey(_use), findsNothing);

      router.pop();
      await _settle(tester);
      expect(find.byKey(_use), findsOneWidget);
      await _finish(tester, cubit);
    });

    testWidgets('waits on the other tabs too', (tester) async {
      final repo = FakeRewardsRepository.answering(rewardsSnapshot());
      final cubit = await loadedRewards(repo);
      final router = await pumpHome(tester, rewards: cubit);

      router.go(AppRoutes.arena);
      await _settle(tester);
      repo.read = () async => Right(rewardsSnapshot(laurel: true));
      await tester.runAsync(cubit.refresh);
      await _settle(tester);
      expect(find.byKey(_use), findsNothing);

      router.go(AppRoutes.home);
      await _settle(tester);
      expect(find.byKey(_use), findsOneWidget);
      await _finish(tester, cubit);
    });

    testWidgets('with reduced motion it simply appears', (tester) async {
      final cubit = await loadedRewards(
        FakeRewardsRepository.answering(rewardsSnapshot(laurel: true)),
      );
      await pumpHome(tester, rewards: cubit, reduceMotion: true);
      await tester.pump();
      await tester.pump();
      expect(find.byKey(_use), findsOneWidget);
      await _finish(tester, cubit);
    });

    testWidgets('Home works as before without the rewards (missing server)', (
      tester,
    ) async {
      final repo = FakeRewardsRepository(FakeRewardsRepository.missing);
      final cubit = await loadedRewards(repo);
      await pumpHome(tester, rewards: cubit);
      await _settle(tester);
      expect(tester.takeException(), isNull);
      expect(find.byKey(_use), findsNothing);
      expect(find.byKey(const Key('home-tab-bar')), findsOneWidget);
      await _finish(tester, cubit);
    });
  });

  group('the face on the Me tab of the tab bar', () {
    PlayerAvatar tabFace(WidgetTester tester) => tester.widget<PlayerAvatar>(
      find.descendant(
        of: find.byKey(const Key('home-profile-chip')),
        matching: find.byType(PlayerAvatar),
      ),
    );

    testWidgets('wears the frame of the account', (tester) async {
      final repo = FakeRewardsRepository.answering(
        rewardsSnapshot(frame: FrameId.moon, moon: true),
      );
      final cubit = await loadedRewards(repo);
      await pumpHome(tester, rewards: cubit);
      // The moon was celebrated at once; close it to see the bar.
      await _settle(tester);
      await tester.tap(find.byKey(_later));
      await _settle(tester);

      expect(tabFace(tester).frameId, FrameId.moon);

      repo.read = () async => Right(rewardsSnapshot(moon: true));
      await tester.runAsync(cubit.refresh);
      await _settle(tester);
      expect(tabFace(tester).frameId, FrameId.plain);
      await _finish(tester, cubit);
    });

    testWidgets('is plain without rewards', (tester) async {
      await pumpHome(tester);
      expect(tabFace(tester).frameId, FrameId.plain);
    });
  });
}
