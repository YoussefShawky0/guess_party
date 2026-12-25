part of '../friends_view.dart';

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

  void _openHistory(FriendPerson person) =>
      context.push<void>(AppRoutes.friendHistory(person.userId));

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
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            color: AppColors.of(dialogContext).textPrimary,
          ),
        ),
        content: Text(
          body,
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            color: AppColors.of(dialogContext).textSecondary,
          ),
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

  Widget _header(String text, {double top = 20, bool quiet = false}) {
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(2, top, 2, 9),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.titleLarge!.copyWith(
            color: AppColors.of(context).textPrimary,
            fontSize: quiet ? 14 : 17,
          ),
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
    final noPeople = overview.friends.isEmpty && overview.incoming.isEmpty;

    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        controller: ShellTab.scrollOf(context, HomeTab.crew),
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 18),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TabTitle(l10n.tabCrew),
                      if (overview.incoming.isNotEmpty) ...[
                        _header(l10n.friendsIncomingTitle),
                        for (final p in overview.incoming)
                          IncomingRequestRow(
                            key: ValueKey('incoming-${p.userId}'),
                            person: p,
                            busy: busy.contains(p.userId),
                            onAccept: () => _run(
                              () => _cubit.respond(p.userId, accept: true),
                            ),
                            onDecline: () => _run(
                              () => _cubit.respond(p.userId, accept: false),
                            ),
                            onBlock: () =>
                                _onFriendMenu(p, FriendMenuAction.block),
                          ),
                      ],
                      if (overview.friends.isNotEmpty) ...[
                        _header(
                          l10n.friendsListCount(overview.friends.length),
                          top: overview.incoming.isEmpty ? 0 : 20,
                        ),
                        for (final (index, p) in overview.friends.indexed)
                          FriendRow(
                            key: ValueKey('friend-${p.userId}'),
                            person: p,
                            busy: busy.contains(p.userId),
                            onMenu: (action) => _onFriendMenu(p, action),
                            onOpen: () => _openHistory(p),
                            divided: index > 0,
                          ),
                      ] else if (noPeople) ...[
                        const SizedBox(height: 24),
                        const _EmptyState(),
                      ],
                      const SizedBox(height: 20),
                      const AddByCodeCard(),
                      const SizedBox(height: 22),
                      FriendCodeCard(code: overview.myFriendCode),
                      if (widget.isGuest && overview.friends.isNotEmpty) ...[
                        const SizedBox(height: 24),
                        const _GuestNudge(),
                      ],
                      if (overview.outgoing.isNotEmpty) ...[
                        _header(l10n.friendsSentTitle, quiet: true),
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
                          onUnblock: (p) =>
                              _run(() => _cubit.unblock(p.userId)),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: FriendCodeShareButton(code: overview.myFriendCode),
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
