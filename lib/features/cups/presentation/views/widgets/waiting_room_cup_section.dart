import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/cups/presentation/cubit/room_cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_picker_sheet.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/soft_text.dart';

const minCupMembersInRoom = 3;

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
        if (cup == null && (!isHost || !hasChoices)) {
          return const SizedBox.shrink();
        }

        final l10n = context.l10n;
        final colors = AppColors.of(context);
        final label = cup == null ? l10n.cupPlayFor : isolate(cup.name);
        final radius = BorderRadius.circular(18);
        return Padding(
          padding: const EdgeInsets.only(top: 18),
          child: Column(
            key: const Key('waiting-room-cup'),
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: colors.surface,
                borderRadius: radius,
                child: InkWell(
                  key: isHost ? const Key('waiting-room-cup-button') : null,
                  borderRadius: radius,
                  onTap: isHost
                      ? () => showCupPickerSheet(context: context, cubit: cubit)
                      : null,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      child: Row(
                        spacing: 10,
                        children: [
                          const FeatureIcon(GameFeature.cup, size: 20),
                          Expanded(
                            child: Text(
                              label,
                              key: isHost
                                  ? null
                                  : const Key('waiting-room-cup-name'),
                              style: Theme.of(context).textTheme.titleLarge!
                                  .copyWith(
                                    color: colors.textPrimary,
                                    fontSize: 16,
                                  ),
                            ),
                          ),
                          if (isHost && cup != null)
                            Text(
                              l10n.waitingStageCupChange,
                              style: softText(context, color: colors.textMuted),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (cup != null && roomCup!.membersInRoom < minCupMembersInRoom)
                _hint(
                  context,
                  const Key('waiting-room-cup-need-members'),
                  l10n.cupNeedMembers,
                ),
              if (cup != null && !roomCup!.isMember)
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
    padding: const EdgeInsets.only(top: 4),
    child: Text(
      text,
      key: key,
      textAlign: TextAlign.center,
      style: softText(context),
    ),
  );
}
