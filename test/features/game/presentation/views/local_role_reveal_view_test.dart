import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/character.dart';
import 'package:guess_party/features/game/domain/entities/local_role_reveal_data.dart';
import 'package:guess_party/features/game/domain/repositories/game_repository.dart';
import 'package:guess_party/features/game/presentation/cubit/local_role_reveal_cubit.dart';
import 'package:guess_party/features/game/presentation/views/local_role_reveal_view.dart';
import 'package:guess_party/features/game/presentation/views/widgets/local_role_reveal/role_reveal_action_button.dart';
import 'package:guess_party/l10n/app_localizations.dart';
import 'package:guess_party/shared/design/flip_card.dart';

import '../../../../helpers/critical_layout.dart';
import '../../../../helpers/game_test_fixtures.dart';
import '../../../../helpers/game_ui_helpers.dart';

void main() {
  setUpAll(loadGameFonts);

  for (final (:size, :scale, :locale) in criticalLayouts) {
    testWidgets(
      'shared reveal fits at $size scale $scale ${locale.languageCode}',
      (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final cubit = LocalRoleRevealCubit(repository: _Repository(wide: true));
        addTearDown(cubit.close);
        await tester.pumpWidget(
          gameTestApp(
            locale: locale,
            textScale: scale,
            home: BlocProvider.value(
              value: cubit,
              child: const LocalRoleRevealScreen(roomId: 'room-1'),
            ),
          ),
        );
        await cubit.load('room-1');
        await tester.pumpAndSettle();
        final action = find.byType(RoleRevealActionButton);
        await expectReachableAction(tester, action, size);
        await tester.tap(action);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          tester.widget<FlipCard>(find.byType(FlipCard)).isFlipped,
          isTrue,
        );
      },
    );
  }

  for (final lifecycle in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    testWidgets('shared role covers immediately on ${lifecycle.name}', (
      tester,
    ) async {
      final cubit = LocalRoleRevealCubit(repository: _Repository());
      addTearDown(cubit.close);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: BlocProvider.value(
            value: cubit,
            child: const LocalRoleRevealScreen(roomId: 'room-1'),
          ),
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      addTearDown(
        () => tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        ),
      );
      await cubit.load('room-1');
      await tester.pumpAndSettle();

      final button = find.byType(RoleRevealActionButton);
      final flip = find.byType(FlipCard);
      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.widget<FlipCard>(flip).isFlipped, isTrue);

      tester.binding.handleAppLifecycleStateChanged(lifecycle);
      // Enable frames again even when paused. The first available frame
      // must already show the cover.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(tester.widget<FlipCard>(flip).isFlipped, isFalse);
      expect(find.text('Secret zebra'), findsNothing);

      await tester.tap(button);
      await tester.pumpAndSettle();
      expect(tester.widget<FlipCard>(flip).isFlipped, isTrue);
    });
  }
}

class _Repository extends Fake implements GameRepository {
  _Repository({this.wide = false});
  final bool wide;
  @override
  Future<Either<Failure, LocalRoleRevealData>> getLocalRoleRevealData({
    required String roomId,
  }) async => Right(
    LocalRoleRevealData(
      roundId: 'round-1',
      imposterPlayerId: wide ? 'p9' : 'guest-player',
      character: const Character(
        id: 'zebra',
        name: 'Secret zebra',
        emoji: '',
        category: 'animals',
        difficulty: 'easy',
        isActive: true,
      ),
      players: wide
          ? [
              for (var i = 0; i < 10; i++)
                Player(
                  id: 'p$i',
                  roomId: 'room-1',
                  userId: 'u$i',
                  username: wideName,
                  score: 0,
                  isHost: i == 0,
                  isOnline: true,
                ),
            ]
          : phase2Players,
    ),
  );
}
