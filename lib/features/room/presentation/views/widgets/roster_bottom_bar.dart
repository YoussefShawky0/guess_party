import 'package:flutter/material.dart';
import 'package:guess_party/features/room/domain/local_roster.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'roster_controller.dart';
import 'setup_bottom_bar.dart';

/// The pinned "Start game" bar of step 2, with the reason it may be blocked.
class RosterBottomBar extends StatelessWidget {
  const RosterBottomBar({
    super.key,
    required this.roster,
    required this.check,
    required this.loading,
    required this.onStart,
  });

  final RosterController roster;
  final LocalRosterCheck check;
  final bool loading;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ready = check.isReady;
    final reason = ready
        ? null
        : roster.hasShownIssue(check)
        ? l10n.rosterFixNames
        : check.missingPlayers > 0
        ? l10n.rosterMissing(check.missingPlayers)
        : l10n.rosterFixNames;
    return SetupBottomBar(
      label: l10n.rosterStartGame,
      onPressed: ready && !loading ? onStart : null,
      onBlockedTap: loading ? null : roster.markAttempted,
      disabledReason: reason,
      isLoading: loading,
    );
  }
}
