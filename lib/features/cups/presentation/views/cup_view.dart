import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/cups/domain/entities/cup_detail.dart';
import 'package:guess_party/features/cups/presentation/cubit/cup_cubit.dart';
import 'package:guess_party/features/cups/presentation/cup_text.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_code_card.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_standing_row.dart';
import 'package:guess_party/features/friends/presentation/views/widgets/friend_code_card.dart'
    show formatFriendCode;
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_stage.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

part 'widgets/cup_detail_body.dart';

/// One cup: time left, standings, code, how it works, leave.
/// Needs a [CupCubit] above it.
class CupView extends StatefulWidget {
  const CupView({super.key, this.share = shareText});

  /// Where the standings and the code go. Replaced in tests.
  final ShareText share;

  @override
  State<CupView> createState() => _CupViewState();
}

class _CupViewState extends State<CupView> {
  CupCubit get _cubit => context.read<CupCubit>();

  Future<void> _refresh() async {
    final cubit = _cubit;
    await cubit.load();
    if (!mounted) return;
    // A failed refresh keeps what is on screen and says so once.
    final state = cubit.state;
    if (state.cup != null && state.loadError != null) {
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
      context.go(AppRoutes.arena);
    }
  }

  Future<void> _leave(CupDetail cup) async {
    final l10n = context.l10n;
    final cubit = _cubit;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.of(dialogContext).surface,
        title: Text(
          l10n.cupLeaveTitle(isolate(cup.name)),
          style: Theme.of(dialogContext).textTheme.titleLarge!.copyWith(
            color: AppColors.of(dialogContext).textPrimary,
          ),
        ),
        content: Text(
          l10n.cupLeaveBody,
          style: softText(dialogContext, size: 13),
        ),
        actions: [
          TextButton(
            key: const Key('cup-leave-cancel'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(dialogContext.l10n.cancel),
          ),
          TextButton(
            key: const Key('cup-leave-confirm'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(dialogContext.l10n.leave),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    final AppErrorCode? error = await cubit.leave();
    if (!mounted) return;
    if (error != null) {
      // Pressing twice is not a failure worth a message.
      if (error != AppErrorCode.duplicateAction) {
        ErrorSnackBar.show(context, localizedErrorMessage(l10n, error));
      }
      return;
    }
    ErrorSnackBar.showSuccess(context, l10n.cupLeftNotice);
    _goBack();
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
              child: PageHeader(title: context.l10n.cupsTitle, onBack: _goBack),
            ),
            Expanded(
              child: BlocBuilder<CupCubit, CupState>(
                builder: (context, state) {
                  final cup = state.cup;
                  if (cup == null) {
                    final code = state.loadError;
                    if (code != null && !state.isLoading) {
                      return ErrorScreen(
                        key: const Key('cup-error'),
                        message: localizedErrorMessage(context.l10n, code),
                        onRetry: () => context.read<CupCubit>().load(),
                        onGoBack: _goBack,
                      );
                    }
                    return Center(
                      child: CircularProgressIndicator(
                        key: const Key('cup-loading'),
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
                            child: _Body(
                              cup: cup,
                              isLeaving: state.isLeaving,
                              share: widget.share,
                              onLeave: () => _leave(cup),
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
