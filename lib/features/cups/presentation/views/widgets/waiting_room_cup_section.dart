import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_picker_sheet.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Cup members a room needs for its game to count.
const minCupMembersInRoom = 3;

/// Waiting room, Online Mode: the host picks the cup, everyone else sees which
/// one it is.
///
/// Shows nothing while there is nothing to say: no answer yet, a failed call,
/// a host without running cups, a room without a cup for the others. It sits
/// below the players list and above "Start", so when it appears no button
/// moves.
class WaitingRoomCupSection extends StatelessWidget {
  const WaitingRoomCupSection({
    super.key,
    required this.cubit,
    required this.isHost,
  });

  final RoomCupCubit cubit;
  final bool isHost;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RoomCupCubit, RoomCupState>(
      bloc: cubit,
      builder: (context, state) {
        final roomCup = state.roomCup;
        final cup = roomCup?.cup;
        final hasChoices = state.choices?.isNotEmpty ?? false;
        // A host who already has a cup can always change or clear it.
        if (isHost ? (cup == null && !hasChoices) : cup == null) {
          return const SizedBox.shrink();
        }

        final l10n = context.l10n;
        final colors = AppColors.of(context);
        final tokens = GameTokens.of(context);
        final label = cup == null
            ? l10n.cupPlayFor
            : l10n.cupPlayingFor(isolate(cup.name));

        return Padding(
          padding: EdgeInsetsDirectional.only(top: tokens.spacing.md),
          child: Column(
            key: const Key('waiting-room-cup'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isHost)
                GameButton(
                  key: const Key('waiting-room-cup-button'),
                  variant: GameButtonVariant.secondary,
                  size: GameButtonSize.md,
                  label: label,
                  icon: const FaIcon(FontAwesomeIcons.trophy),
                  onPressed: () =>
                      showCupPickerSheet(context: context, cubit: cubit),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const FaIcon(
                      FontAwesomeIcons.trophy,
                      size: 16,
                      color: AppColors.goldMedal,
                    ),
                    SizedBox(width: tokens.spacing.sm),
                    Flexible(
                      child: Text(
                        label,
                        key: const Key('waiting-room-cup-name'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: colors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              if (cup != null &&
                  roomCup != null &&
                  roomCup.membersInRoom < minCupMembersInRoom)
                _hint(
                  context,
                  const Key('waiting-room-cup-need-members'),
                  l10n.cupNeedMembers,
                ),
              if (cup != null && roomCup != null && !roomCup.isMember)
                _hint(
                  context,
                  const Key('waiting-room-cup-not-member'),
                  l10n.cupNotMember,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _hint(BuildContext context, Key key, String text) => Padding(
    padding: EdgeInsetsDirectional.only(top: GameTokens.of(context).spacing.xs),
    child: Text(
      text,
      key: key,
      textAlign: TextAlign.center,
      style: TextStyle(color: AppColors.of(context).textMuted, fontSize: 13),
    ),
  );
}
