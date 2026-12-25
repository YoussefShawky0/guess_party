import 'package:flutter/material.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';

import 'create_room_step_two.dart';
import 'roster_controller.dart';

/// Step 2 as a page: its header under the status bar, then the roster.
class CreateRoomStepTwoPage extends StatelessWidget {
  const CreateRoomStepTwoPage({
    super.key,
    required this.onBack,
    required this.roster,
    required this.check,
    required this.storeService,
    required this.enabled,
    required this.savedGroup,
    required this.offerGroup,
    required this.onUseGroup,
    required this.onForgetGroup,
  });

  final VoidCallback onBack;
  final RosterController roster;
  final LocalRosterCheck check;
  final StoreService storeService;
  final bool enabled;
  final LocalGroup? savedGroup;
  final bool offerGroup;
  final ValueChanged<LocalGroup> onUseGroup;
  final VoidCallback onForgetGroup;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            children: [
              PageHeader(
                key: const Key('roster-back'),
                title: context.l10n.whoPlaysTitle,
                onBack: onBack,
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const ValueKey('create-room-step-2'),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                  child: CreateRoomStepTwo(
                    roster: roster,
                    check: check,
                    storeService: storeService,
                    enabled: enabled,
                    savedGroup: savedGroup,
                    offerGroup: offerGroup,
                    onUseGroup: onUseGroup,
                    onForgetGroup: onForgetGroup,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
