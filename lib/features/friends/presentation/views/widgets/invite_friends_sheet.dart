import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/cubit/invite_friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_person_avatar.dart';
import 'package:guess_party/features/room/presentation/cubit/room_cubit.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Opens the "Invite friends" sheet.
///
/// Sheets are separate routes and do not see the page's providers, so both
/// cubits are passed along. [inviteCubit] is owned by the caller and outlives
/// the sheet: that is what keeps the "Invited" marks after closing it.
Future<void> showInviteFriendsSheet({
  required BuildContext context,
  required InviteFriendsCubit inviteCubit,
  required RoomCubit roomCubit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: AppColors.of(context).surface,
    builder: (_) => MultiBlocProvider(
      providers: [
        BlocProvider<InviteFriendsCubit>.value(value: inviteCubit),
        BlocProvider<RoomCubit>.value(value: roomCubit),
      ],
      child: const InviteFriendsSheet(),
    ),
  );
}

/// Friends to invite to this waiting room. Friends who are already online in
/// the room are hidden. Any room member may invite.
class InviteFriendsSheet extends StatefulWidget {
  const InviteFriendsSheet({super.key});

  @override
  State<InviteFriendsSheet> createState() => _InviteFriendsSheetState();
}

class _InviteFriendsSheetState extends State<InviteFriendsSheet> {
  /// Last failed invite. Shown inside the sheet: a snackbar would sit behind it.
  AppErrorCode? _inviteError;

  @override
  void initState() {
    super.initState();
    // The cubit lives as long as the waiting room and keeps the list and the
    // marks while it refreshes, so new friends show up on reopening.
    final cubit = context.read<InviteFriendsCubit>();
    if (!cubit.state.isLoading) cubit.load();
  }

  Future<void> _invite(FriendPerson friend) async {
    if (_inviteError != null) setState(() => _inviteError = null);
    final code = await context.read<InviteFriendsCubit>().invite(friend.userId);
    if (!mounted || code == null) return;
    setState(() => _inviteError = code);
  }

  /// Account ids of people online in the room right now.
  Set<String> _onlineUserIds(RoomState state) {
    if (state is! RoomDetailsLoaded) return const {};
    return {
      for (final p in state.players ?? const [])
        if (p.isOnline) p.userId,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          tokens.spacing.lg,
          tokens.spacing.lg,
          tokens.spacing.lg,
          tokens.spacing.xl,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.inviteFriendsTitle,
              style: TextStyle(
                color: colors.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: tokens.spacing.md),
            if (_inviteError != null)
              Padding(
                padding: EdgeInsetsDirectional.only(bottom: tokens.spacing.md),
                child: Semantics(
                  liveRegion: true,
                  child: Text(
                    localizedErrorMessage(l10n, _inviteError!),
                    key: const Key('invite-friends-action-error'),
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            Flexible(
              child: BlocBuilder<InviteFriendsCubit, InviteFriendsState>(
                builder: (context, state) => BlocBuilder<RoomCubit, RoomState>(
                  builder: (context, roomState) =>
                      _content(context, state, _onlineUserIds(roomState)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    InviteFriendsState state,
    Set<String> online,
  ) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final friends = state.friends;

    if (friends == null) {
      if (state.loadError != null && !state.isLoading) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              localizedErrorMessage(l10n, state.loadError!),
              key: const Key('invite-friends-error'),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textPrimary, fontSize: 16),
            ),
            const SizedBox(height: 16),
            GameButton(
              key: const Key('invite-friends-retry'),
              label: l10n.retry,
              size: GameButtonSize.md,
              onPressed: () => context.read<InviteFriendsCubit>().load(),
            ),
          ],
        );
      }
      return Padding(
        padding: const EdgeInsetsDirectional.symmetric(vertical: 24),
        child: Center(
          child: CircularProgressIndicator(
            key: const Key('invite-friends-loading'),
            color: AppColors.primary,
          ),
        ),
      );
    }

    if (friends.isEmpty) {
      return _message(
        const Key('invite-friends-empty'),
        l10n.inviteFriendsEmpty,
      );
    }

    final visible = [
      for (final f in friends)
        if (!online.contains(f.userId)) f,
    ];
    if (visible.isEmpty) {
      return _message(
        const Key('invite-friends-all-here'),
        l10n.inviteFriendsAllHere,
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      itemCount: visible.length,
      itemBuilder: (context, index) {
        final friend = visible[index];
        final invited = state.invitedUserIds.contains(friend.userId);
        final busy = state.busyUserIds.contains(friend.userId);
        return _FriendInviteRow(
          friend: friend,
          invited: invited,
          busy: busy,
          onInvite: () => _invite(friend),
        );
      },
    );
  }

  Widget _message(Key key, String text) => Padding(
    padding: const EdgeInsetsDirectional.symmetric(vertical: 16),
    child: Text(
      text,
      key: key,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: AppColors.of(context).textSecondary,
        fontSize: 16,
      ),
    ),
  );
}

class _FriendInviteRow extends StatelessWidget {
  const _FriendInviteRow({
    required this.friend,
    required this.invited,
    required this.busy,
    required this.onInvite,
  });

  final FriendPerson friend;
  final bool invited;
  final bool busy;
  final VoidCallback onInvite;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    return ConstrainedBox(
      key: Key('invite-row-${friend.userId}'),
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: EdgeInsetsDirectional.symmetric(vertical: tokens.spacing.xs),
        child: Row(
          children: [
            FriendPersonAvatar(person: friend),
            SizedBox(width: tokens.spacing.md),
            Expanded(
              child: Text(
                friend.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: colors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(width: tokens.spacing.sm),
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 112),
              child: GameButton(
                key: Key('invite-button-${friend.userId}'),
                label: invited
                    ? l10n.inviteFriendInvited
                    : l10n.inviteFriendAction,
                size: GameButtonSize.md,
                variant: invited
                    ? GameButtonVariant.secondary
                    : GameButtonVariant.primary,
                isLoading: busy,
                onPressed: invited || busy ? null : onInvite,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
