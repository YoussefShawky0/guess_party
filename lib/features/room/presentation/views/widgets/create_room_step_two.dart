import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';

import 'roster_controller.dart';
import 'roster_step.dart';
import 'saved_group_card.dart';

/// Step 2 of a Shared-Device room: the saved group offer above the roster.
class CreateRoomStepTwo extends StatelessWidget {
  const CreateRoomStepTwo({
    super.key,
    required this.roster,
    required this.check,
    required this.storeService,
    required this.enabled,
    required this.savedGroup,
    required this.offerGroup,
    required this.onUseGroup,
    required this.onForgetGroup,
  });

  final RosterController roster;
  final LocalRosterCheck check;
  final StoreService storeService;
  final bool enabled;

  /// The group remembered on this phone, if any.
  final LocalGroup? savedGroup;

  /// False for a rematch or after the group was forgotten.
  final bool offerGroup;
  final void Function(LocalGroup group) onUseGroup;
  final VoidCallback onForgetGroup;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final group = savedGroup;
    final showGroup =
        offerGroup &&
        group != null &&
        group.names.isNotEmpty &&
        roster.allBlank;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showGroup) ...[
          SavedGroupCard(
            names: group.names,
            onUse: () => onUseGroup(group),
            onForget: onForgetGroup,
          ),
          SizedBox(height: tokens.spacing.lg),
        ],
        RosterStep(
          roster: roster,
          check: check,
          storeService: storeService,
          enabled: enabled,
        ),
      ],
    );
  }
}
