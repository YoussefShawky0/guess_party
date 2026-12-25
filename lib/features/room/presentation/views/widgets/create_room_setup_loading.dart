import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/shimmer.dart';

import 'category_tile_grid.dart';
import 'count_stepper.dart';

class CreateRoomSetupLoading extends StatelessWidget {
  const CreateRoomSetupLoading({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final gap = SizedBox(height: tokens.spacing.xl - 4);
    final smallGap = SizedBox(height: tokens.spacing.sm);
    final radius = tokens.radius.md;

    return Shimmer(
      key: const Key('create-room-setup-loading'),
      label: context.l10n.createBlockedSetup,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            spacing: 4,
            children: [
              for (var i = 0; i < 2; i++)
                Expanded(child: ShimmerBlock(height: 56, radius: radius)),
            ],
          ),
          smallGap,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ShimmerBlock(width: 216, height: 16, radius: radius),
          ),
          smallGap,
          gap,
          SizedBox(
            height: 48,
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: ShimmerBlock(width: 160, height: 18, radius: radius),
            ),
          ),
          smallGap,
          const CategoryLoadingGrid(),
          gap,
          ShimmerBlock(
            height: CountStepper.buttonSize + 2 * tokens.spacing.sm,
            radius: radius,
          ),
          gap,
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: ShimmerBlock(width: 110, height: 18, radius: radius),
          ),
          smallGap,
          Row(
            spacing: tokens.spacing.sm,
            children: [
              for (final _ in RoomSetupLimits.hintSecondsOptions)
                Expanded(child: ShimmerBlock(height: 48, radius: radius)),
            ],
          ),
        ],
      ),
    );
  }
}
