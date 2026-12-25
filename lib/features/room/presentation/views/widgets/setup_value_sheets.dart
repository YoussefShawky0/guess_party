import 'package:flutter/material.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';

import 'count_stepper.dart';
import 'create_room_form.dart';
import 'hint_time_chips.dart';
import 'setup_sheet.dart';

/// The sheets behind the small tiles. They change [form] while they are open
/// and rebuild from it, so the value is already kept when they close.
Future<void> showRoundsSheet(BuildContext context, CreateRoomForm form) {
  return _show(context, form, (context) {
    final l10n = context.l10n;
    final rounds = form.draft.rounds;
    return SetupSheetBody(
      title: l10n.numberOfRounds,
      child: CountStepper(
        keyPrefix: 'rounds',
        label: l10n.numberOfRounds,
        value: rounds,
        min: RoomSetupLimits.minRounds,
        max: RoomSetupLimits.maxRounds,
        onChanged: form.setRounds,
        semanticValue: l10n.roundCount(rounds),
        showLabel: false,
      ),
    );
  });
}

Future<void> showHintTimeSheet(BuildContext context, CreateRoomForm form) {
  return _show(
    context,
    form,
    (context) => SetupSheetBody(
      title: context.l10n.hintTimeTitle,
      child: HintTimeChips(
        selectedSeconds: form.draft.hintSeconds,
        onChanged: form.setHintSeconds,
      ),
    ),
  );
}

Future<void> showPlayersSheet(BuildContext context, CreateRoomForm form) {
  return _show(context, form, (context) {
    final l10n = context.l10n;
    final players = form.draft.maxPlayers;
    return SetupSheetBody(
      title: l10n.maxPlayers,
      child: CountStepper(
        keyPrefix: 'max-players',
        label: l10n.maxPlayers,
        value: players,
        min: RoomSetupLimits.minPlayers,
        max: RoomSetupLimits.maxPlayers,
        onChanged: form.setMaxPlayers,
        semanticValue: l10n.playerCount(players),
        showLabel: false,
      ),
    );
  });
}

Future<void> _show(
  BuildContext context,
  CreateRoomForm form,
  WidgetBuilder content,
) {
  return showSetupSheet<void>(
    context,
    builder: (_) => ListenableBuilder(
      listenable: form,
      builder: (context, _) => content(context),
    ),
  );
}
