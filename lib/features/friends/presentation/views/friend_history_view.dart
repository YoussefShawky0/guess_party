import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/friends/domain/entities/friend_history.dart';
import 'package:guess_party/features/friends/domain/entities/friend_person.dart';
import 'package:guess_party/features/friends/presentation/cubit/friend_history_cubit.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_history_widgets.dart';
import 'package:guess_party/features/season/presentation/widgets/album_link.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

part 'widgets/friend_history_body.dart';

/// What I did with one friend. Needs a [FriendHistoryCubit] above it.
class FriendHistoryView extends StatefulWidget {
  /// The signed-in player, for their column. The name shown is always "You".
  final String myUserId;
  final String? myAvatarId;

  const FriendHistoryView({super.key, required this.myUserId, this.myAvatarId});

  @override
  State<FriendHistoryView> createState() => _FriendHistoryViewState();
}

class _FriendHistoryViewState extends State<FriendHistoryView> {
  Future<void> _refresh() async {
    final cubit = context.read<FriendHistoryCubit>();
    await cubit.load();
    if (!mounted) return;
    // A failed refresh keeps what is on screen and says so once.
    final state = cubit.state;
    if (state.history != null && state.loadError != null) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.loadError!),
      );
    }
  }

  void _goBack() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.friends);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Column(
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: PageHeader(
                title: context.l10n.friendHistoryTitle,
                onBack: _goBack,
              ),
            ),
            Expanded(
              child: BlocBuilder<FriendHistoryCubit, FriendHistoryState>(
                builder: (context, state) {
                  final history = state.history;
                  if (history == null) {
                    final code = state.loadError;
                    if (code != null && !state.isLoading) {
                      final unavailable = code == AppErrorCode.notFriends;
                      return ErrorScreen(
                        key: unavailable
                            ? const Key('friend-history-unavailable')
                            : const Key('friend-history-error'),
                        message: unavailable
                            ? context.l10n.friendHistoryUnavailable
                            : localizedErrorMessage(context.l10n, code),
                        onRetry: unavailable
                            ? null
                            : () => context.read<FriendHistoryCubit>().load(),
                        onGoBack: unavailable ? _goBack : null,
                      );
                    }
                    return Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        18,
                        8,
                        18,
                        24,
                      ),
                      children: [
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 600),
                            child: AlbumLink(
                              onTap: () => context.push<void>(
                                AppRoutes.friendAlbum(history.friend.userId),
                                extra: history.friend,
                              ),
                            ),
                          ),
                        ),
                        Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 600),
                            child: _HistoryBody(
                              history: history,
                              me: FriendPerson(
                                userId: widget.myUserId,
                                displayName: context.l10n.friendHistoryYou,
                                avatarId: widget.myAvatarId,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
