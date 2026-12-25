import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/friends/domain/entities/friend_room_invite.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_invites_cubit.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/challenge_now.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/cup_now.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/home_now.dart';
import 'package:guess_party/features/home/presentation/views/widgets/home_now/invite_now.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// The one card under Home's buttons, or nothing. See [pickHomeNow] for the
/// order. The numbers are the ones that arrived with the data; nothing ticks.
///
/// Every cubit is optional: without its provider that kind is just skipped.
class HomeNowCard extends StatefulWidget {
  const HomeNowCard({
    super.key,
    required this.onOpenArena,
    required this.onOpenCup,
    required this.onJoined,
  });

  final VoidCallback onOpenArena;

  /// The id of the cup.
  final ValueChanged<String> onOpenCup;

  /// The id of the room that was joined.
  final ValueChanged<String> onJoined;

  @override
  State<HomeNowCard> createState() => _HomeNowCardState();
}

class _HomeNowCardState extends State<HomeNowCard> {
  /// The invite whose answer we wait for. Set at once on the tap, so a second
  /// tap in the same frame cannot join twice.
  String? _joiningId;

  /// Invites the player swiped away. Hidden here at once, whatever the cubit
  /// does, so a dismissed card can never stay in the tree.
  final _declinedIds = <String>{};

  void _decline(FriendInvitesCubit cubit, FriendRoomInvite invite) {
    setState(() => _declinedIds.add(invite.id));
    // Telling the server is best effort; Home looks the same without it.
    try {
      unawaited(cubit.decline(invite).catchError((_) {}));
    } catch (_) {}
  }

  /// Waits here, not in the invite's card: the server's live update can take
  /// that card away before the answer arrives, and the player must still get
  /// to the room.
  Future<void> _join(FriendInvitesCubit cubit, FriendRoomInvite invite) async {
    if (_joiningId != null) return;
    setState(() => _joiningId = invite.id);
    final result = await cubit.accept(invite);
    if (!mounted) return;
    setState(() => _joiningId = null);
    result.fold(
      (failure) => ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, failure.code),
      ),
      (joined) => widget.onJoined(joined.roomId),
    );
  }

  @override
  Widget build(BuildContext context) {
    return _Watch<FriendInvitesCubit, FriendInvitesState>(
      builder: (context, invitesCubit, invites) => _Watch<CupsCubit, CupsState>(
        builder: (context, _, cups) => _Watch<ChallengesCubit, ChallengesState>(
          builder: (context, _, challenges) {
            final inviteList = [
              for (final invite
                  in invites?.invites ?? const <FriendRoomInvite>[])
                if (!_declinedIds.contains(invite.id)) invite,
            ];
            // An invite that is being joined stays on screen, even if
            // something else would now outrank it.
            final joiningId = invites?.joiningInviteId ?? _joiningId;
            final joining = inviteList
                .where((invite) => invite.id == joiningId)
                .firstOrNull;
            final pick = joining != null
                ? NowInvite(joining)
                : pickHomeNow(
                    invites: inviteList,
                    cups: cups?.loadError == null ? cups?.data : null,
                    challenges: challenges?.dataIfCurrent,
                  );
            return _Fading(child: _build(pick, invitesCubit, joiningId));
          },
        ),
      ),
    );
  }

  Widget _build(
    HomeNow? pick,
    FriendInvitesCubit? invitesCubit,
    String? joiningId,
  ) {
    return switch (pick) {
      NowInvite(:final invite) when invitesCubit != null => InviteNow(
        key: ValueKey('invite-${invite.id}'),
        invite: invite,
        isJoining: joiningId == invite.id,
        onJoin: () => _join(invitesCubit, invite),
        onDecline: () => _decline(invitesCubit, invite),
      ),
      NowInvite() || null => const SizedBox.shrink(key: ValueKey('none')),
      NowCup(:final cup) => CupNow(
        key: ValueKey('cup-${cup.id}'),
        cup: cup,
        onOpen: widget.onOpenCup,
      ),
      NowChallenge(:final challenge, :final timeLeft) => ChallengeNow(
        key: ValueKey('challenge-${challenge.key.name}'),
        challenge: challenge,
        timeLeft: timeLeft,
        onOpen: widget.onOpenArena,
      ),
    };
  }
}

/// Finds a cubit if one is provided and rebuilds with its state; with none,
/// the builder gets nulls.
class _Watch<C extends StateStreamable<S>, S> extends StatelessWidget {
  const _Watch({required this.builder});

  final Widget Function(BuildContext context, C? cubit, S? state) builder;

  @override
  Widget build(BuildContext context) {
    C? cubit;
    try {
      cubit = context.read<C>();
    } catch (_) {
      cubit = null;
    }
    if (cubit == null) return builder(context, null, null);
    return BlocBuilder<C, S>(
      bloc: cubit,
      builder: (context, state) => builder(context, cubit, state),
    );
  }
}

/// A card that appears or changes fades and grows in 200 ms. With reduced
/// motion it just changes.
class _Fading extends StatelessWidget {
  const _Fading({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      layoutBuilder: (current, previous) => Stack(
        fit: StackFit.passthrough,
        alignment: AlignmentDirectional.topStart,
        children: [...previous, ?current],
      ),
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SizeTransition(sizeFactor: animation, child: child),
      ),
      child: child,
    );
  }
}
