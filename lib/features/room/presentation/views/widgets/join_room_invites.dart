import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/player_avatar.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

class JoinRoomInvites extends StatelessWidget {
  const JoinRoomInvites({
    super.key,
    required this.cubit,
    required this.enabled,
    required this.onBusyChanged,
  });

  final FriendInvitesCubit cubit;
  final bool enabled;
  final ValueChanged<bool> onBusyChanged;

  Future<void> _join(BuildContext context, FriendRoomInvite invite) async {
    onBusyChanged(true);
    try {
      final result = await cubit.accept(invite);
      if (!context.mounted) return;
      result.fold(
        (failure) => ErrorSnackBar.show(
          context,
          localizedErrorMessage(context.l10n, failure.code),
        ),
        (joined) => context.go(AppRoutes.roomWaiting(joined.roomId)),
      );
    } finally {
      if (context.mounted) onBusyChanged(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final title = Theme.of(context).textTheme.titleLarge!;
    return BlocBuilder<FriendInvitesCubit, FriendInvitesState>(
      bloc: cubit,
      builder: (context, state) {
        if (state.invites.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.joinCodeInvites, style: title.copyWith(fontSize: 17)),
              const SizedBox(height: 9),
              for (final invite in state.invites)
                Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    spacing: 12,
                    children: [
                      PlayerAvatar(
                        name: invite.inviter.displayName,
                        avatarId: invite.inviter.avatarId,
                        size: 44,
                      ),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              invite.inviter.displayName,
                              style: title.copyWith(fontSize: 16),
                            ),
                            Text(l10n.joinCodeInvite, style: softText(context)),
                          ],
                        ),
                      ),
                      if (state.joiningInviteId == invite.id)
                        const SizedBox.square(
                          dimension: 24,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      else
                        FilledButton(
                          onPressed: enabled && state.joiningInviteId == null
                              ? () => _join(context, invite)
                              : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(44, 44),
                            textStyle: title.copyWith(fontSize: 16),
                          ),
                          child: Text(l10n.friendInviteJoin),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
