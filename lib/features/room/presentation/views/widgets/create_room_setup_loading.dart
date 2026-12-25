import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/game_constants.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/shimmer.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'mode_switch.dart';
import 'setup_tiles.dart';

/// Space around the one-line hint under the mode switch.
const modeHintPadding = EdgeInsetsDirectional.fromSTEB(4, 7, 4, 0);

/// Gap between the hint and the tiles.
const modeHintGap = 10.0;

/// What step 1 shows below the strip while the saved setup loads: the same
/// blocks as the real form, so nothing moves when it arrives. [specs] are the
/// tiles of the real form.
class CreateRoomSetupLoading extends StatelessWidget {
  const CreateRoomSetupLoading({super.key, required this.specs});

  final List<SetupTileSpec> specs;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Shimmer(
      key: const Key('create-room-setup-loading'),
      label: l10n.createBlockedSetup,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Placeholder(
            radius: GameTokens.of(context).radius.md,
            sizedBy: ModeSwitch(
              selectedMode: GameConstants.gameModeOnline,
              enabled: false,
              onChanged: (_) {},
            ),
          ),
          Padding(
            padding: modeHintPadding,
            child: _Placeholder(
              radius: 7,
              widthFactor: .7,
              blockHeight: 14,
              sizedBy: Text(l10n.modeOnlineHint, style: softText(context)),
            ),
          ),
          const SizedBox(height: modeHintGap),
          SetupTileRow(specs: specs, placeholder: true),
        ],
      ),
    );
  }
}

/// A shimmer block that is as big as [sizedBy], which is there but unseen.
/// The real widget then takes the same room at any text size.
class _Placeholder extends StatelessWidget {
  const _Placeholder({
    required this.radius,
    required this.sizedBy,
    this.widthFactor = 1,
    this.blockHeight,
  });

  final double radius;
  final Widget sizedBy;
  final double widthFactor;

  /// Null: the block fills the height.
  final double? blockHeight;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Opacity(opacity: 0, child: sizedBy),
        Positioned.fill(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: FractionallySizedBox(
              widthFactor: widthFactor,
              heightFactor: blockHeight == null ? 1 : null,
              child: ShimmerBlock(height: blockHeight, radius: radius),
            ),
          ),
        ),
      ],
    );
  }
}
