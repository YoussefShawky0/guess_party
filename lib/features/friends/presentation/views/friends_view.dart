import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cups_entry_row.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/cubit/friends_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/add_by_code_card.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_code_card.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_rows.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// My friend code, requests, friends and blocked people.
/// Needs a [FriendsCubit] above it.
class FriendsView extends StatelessWidget {
  /// Guests who have a friend see a card inviting them to secure the account.
  final bool isGuest;

  const FriendsView({super.key, this.isGuest = false});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      appBar: AppBar(
        title: Text(context.l10n.friendsTitle),
        backgroundColor: AppColors.of(context).background,
        foregroundColor: AppColors.of(context).textPrimary,
        elevation: 0,
      ),
      body: AnimatedGameBackground(
        child: BlocBuilder<FriendsCubit, FriendsState>(
          builder: (context, state) {
            if (state.overview == null) {
              if (state.loadError != null && !state.isLoading) {
                return _LoadError(code: state.loadError!);
              }
              return Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              );
            }
            return _FriendsBody(state: state, isGuest: isGuest);
          },
        ),
      ),
    );
  }
}

class _LoadError extends StatelessWidget {
  const _LoadError({required this.code});

  final AppErrorCode code;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              localizedErrorMessage(context.l10n, code),
              key: const Key('friends-load-error'),
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.textPrimary, fontSize: 16),
            ),
            const SizedBox(height: 16),
            GameButton(
              key: const Key('friends-retry'),
              label: context.l10n.retry,
              size: GameButtonSize.md,
              onPressed: () => context.read<FriendsCubit>().load(),
            ),
          ],
        ),
      ),
    );
  }
}

class _FriendsBody extends StatefulWidget {
  const _FriendsBody({required this.state, required this.isGuest});

  final FriendsState state;
  final bool isGuest;

  @override
  State<_FriendsBody> createState() => _FriendsBodyState();
}

class _FriendsBodyState extends State<_FriendsBody> {
  FriendsCubit get _cubit => context.read<FriendsCubit>();

  Future<void> _refresh() async {
    final cubit = _cubit;
    await cubit.load();
    if (!mounted) return;
    // A failed refresh keeps what is on screen and says so once.
    final state = cubit.state;
    if (state.overview != null && state.loadError != null) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.loadError!),
      );
    }
  }

  /// Runs an action that returns an error code (null on success).
  Future<void> _run(Future<AppErrorCode?> Function() action) async {
    final code = await action();
    if (!mounted || code == null) return;
    ErrorSnackBar.show(context, localizedErrorMessage(context.l10n, code));
  }

  Future<void> _onFriendMenu(
    FriendPerson person,
    FriendMenuAction action,
  ) async {
    final l10n = context.l10n;
    final isRemove = action == FriendMenuAction.remove;
    final confirmed = await _confirm(
      title: isRemove
          ? l10n.friendRemoveTitle(person.displayName)
          : l10n.friendBlockTitle(person.displayName),
      body: isRemove ? l10n.friendRemoveBody : l10n.friendBlockBody,
      confirmLabel: isRemove
          ? l10n.friendRemoveConfirm
          : l10n.friendBlockConfirm,
    );
    if (!mounted || !confirmed) return;
    await _run(
      () =>
          isRemove ? _cubit.remove(person.userId) : _cubit.block(person.userId),
    );
  }

  /// Whatever way the player comes back (arrow, gesture, button), the list is
  /// reloaded: the history may have found out the friend is gone.
  Future<void> _openHistory(FriendPerson person) async {
    final cubit = _cubit;
    await context.push<void>(AppRoutes.friendHistory(person.userId));
    if (!mounted) return;
    unawaited(cubit.load());
  }

  Future<void> _blockIncoming(FriendPerson person) async {
    final l10n = context.l10n;
    final confirmed = await _confirm(
      title: l10n.friendBlockTitle(person.displayName),
      body: l10n.friendBlockBody,
      confirmLabel: l10n.friendBlockConfirm,
    );
    if (!mounted || !confirmed) return;
    await _run(() => _cubit.block(person.userId));
  }

  Future<bool> _confirm({
    required String title,
    required String body,
    required String confirmLabel,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).surface,
        title: Text(
          title,
          style: TextStyle(color: AppColors.of(dialogContext).textPrimary),
        ),
        content: Text(
          body,
          style: TextStyle(color: AppColors.of(dialogContext).textSecondary),
        ),
        actions: [
          TextButton(
            key: const Key('friends-confirm-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.cancel),
          ),
          TextButton(
            key: const Key('friends-confirm-ok'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(confirmLabel),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  Widget _header(String text) {
    final tokens = GameTokens.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(
        top: tokens.spacing.xl,
        bottom: tokens.spacing.sm,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.of(context).textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = widget.state;
    final overview = state.overview!;
    final busy = state.busyUserIds;
    final noPeople =
        overview.friends.isEmpty &&
        overview.incoming.isEmpty &&
        overview.outgoing.isEmpty;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 32),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CupsEntryRow(onOpen: () => context.push(AppRoutes.cups)),
                  const SizedBox(height: 16),
                  FriendCodeCard(code: overview.myFriendCode),
                  const SizedBox(height: 16),
                  const AddByCodeCard(),
                  if (overview.incoming.isNotEmpty) ...[
                    _header(l10n.friendsIncomingTitle),
                    for (final p in overview.incoming)
                      IncomingRequestRow(
                        key: ValueKey('incoming-${p.userId}'),
                        person: p,
                        busy: busy.contains(p.userId),
                        onAccept: () =>
                            _run(() => _cubit.respond(p.userId, accept: true)),
                        onDecline: () =>
                            _run(() => _cubit.respond(p.userId, accept: false)),
                        onBlock: () => _blockIncoming(p),
                      ),
                  ],
                  if (widget.isGuest && overview.friends.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    const _GuestNudge(),
                  ],
                  if (overview.friends.isNotEmpty) ...[
                    _header(l10n.friendsListTitle),
                    for (final p in overview.friends)
                      FriendRow(
                        key: ValueKey('friend-${p.userId}'),
                        person: p,
                        busy: busy.contains(p.userId),
                        onMenu: (action) => _onFriendMenu(p, action),
                        onOpen: () => _openHistory(p),
                      ),
                  ] else if (noPeople) ...[
                    const SizedBox(height: 24),
                    const _EmptyState(),
                  ],
                  if (overview.outgoing.isNotEmpty) ...[
                    _header(l10n.friendsSentTitle),
                    for (final p in overview.outgoing)
                      TextActionRow(
                        key: ValueKey('sent-${p.userId}'),
                        rowKey: Key('sent-row-${p.userId}'),
                        person: p,
                        actionLabel: l10n.friendCancelRequest,
                        actionKey: Key('sent-cancel-${p.userId}'),
                        busy: busy.contains(p.userId),
                        onAction: () => _run(() => _cubit.remove(p.userId)),
                      ),
                  ],
                  if (overview.blocked.isNotEmpty)
                    _BlockedSection(
                      people: overview.blocked,
                      busy: busy,
                      onUnblock: (p) => _run(() => _cubit.unblock(p.userId)),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      key: const Key('friends-empty'),
      children: [
        Icon(Icons.group_add_outlined, size: 48, color: colors.textMuted),
        const SizedBox(height: 12),
        Text(
          context.l10n.friendsEmptyTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: colors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          context.l10n.friendsEmptyBody,
          textAlign: TextAlign.center,
          style: TextStyle(color: colors.textMuted, fontSize: 14),
        ),
      ],
    );
  }
}

class _GuestNudge extends StatelessWidget {
  const _GuestNudge();

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      key: const Key('friends-guest-nudge'),
      padding: const EdgeInsetsDirectional.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.l10n.friendsGuestNudge,
            style: TextStyle(color: colors.textPrimary, fontSize: 14),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('friends-guest-upgrade'),
            onPressed: () => context.push(AppRoutes.accountUpgrade),
            icon: const Icon(Icons.mark_email_read_outlined),
            label: Text(context.l10n.secureAccount),
          ),
        ],
      ),
    );
  }
}

/// Collapsed by default: blocked people are rarely needed.
class _BlockedSection extends StatelessWidget {
  const _BlockedSection({
    required this.people,
    required this.busy,
    required this.onUnblock,
  });

  final List<FriendPerson> people;
  final Set<String> busy;
  final ValueChanged<FriendPerson> onUnblock;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: 16),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('friends-blocked-section'),
          initiallyExpanded: false,
          tilePadding: EdgeInsets.zero,
          childrenPadding: EdgeInsetsDirectional.only(bottom: 8),
          iconColor: colors.textSecondary,
          collapsedIconColor: colors.textSecondary,
          title: Text(
            '${context.l10n.friendsBlockedTitle} (${people.length})',
            style: TextStyle(
              color: colors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          children: [
            for (final p in people)
              TextActionRow(
                key: ValueKey('blocked-${p.userId}'),
                rowKey: Key('blocked-row-${p.userId}'),
                person: p,
                actionLabel: context.l10n.friendUnblock,
                actionKey: Key('blocked-unblock-${p.userId}'),
                busy: busy.contains(p.userId),
                onAction: () => onUnblock(p),
              ),
          ],
        ),
      ),
    );
  }
}
