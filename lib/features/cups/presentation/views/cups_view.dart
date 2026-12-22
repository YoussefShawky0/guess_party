import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/cups/domain/entities/cup_summary.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_card.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_entry_sheets.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// My running and finished cups, with "Create a cup" and "Join with a code".
/// Needs a [CupsCubit] above it.
class CupsView extends StatefulWidget {
  const CupsView({super.key});

  @override
  State<CupsView> createState() => _CupsViewState();
}

class _CupsViewState extends State<CupsView> {
  CupsCubit get _cubit => context.read<CupsCubit>();

  Future<void> _refresh() async {
    final cubit = _cubit;
    await cubit.load();
    if (!mounted) return;
    // A failed refresh keeps what is on screen and says so once.
    final state = cubit.state;
    if (state.data != null && state.loadError != null) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.loadError!),
      );
    }
  }

  /// Whatever way the player comes back (arrow, gesture), the list is
  /// reloaded: the cup may have ended, or been left.
  Future<void> _open(String cupId) async {
    final cubit = _cubit;
    await context.push<void>(AppRoutes.cup(cupId));
    if (!mounted) return;
    unawaited(cubit.load());
  }

  Future<void> _create() async {
    final id = await showCreateCupSheet(context: context, cubit: _cubit);
    if (id != null && mounted) await _open(id);
  }

  Future<void> _join() async {
    final id = await showJoinCupSheet(context: context, cubit: _cubit);
    if (id != null && mounted) await _open(id);
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(l10n.cupsTitle),
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
      ),
      body: AnimatedGameBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Always there, so nothing that arrives later moves them.
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    16,
                    tokens.spacing.sm,
                    16,
                    tokens.spacing.sm,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      GameButton(
                        key: const Key('cups-create'),
                        label: l10n.cupsCreateButton,
                        size: GameButtonSize.md,
                        onPressed: _create,
                      ),
                      SizedBox(height: tokens.spacing.sm),
                      GameButton(
                        key: const Key('cups-join'),
                        label: l10n.cupsJoinButton,
                        size: GameButtonSize.md,
                        variant: GameButtonVariant.secondary,
                        onPressed: _join,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: BlocBuilder<CupsCubit, CupsState>(
                    builder: (context, state) {
                      final data = state.data;
                      if (data == null) {
                        final code = state.loadError;
                        if (code != null && !state.isLoading) {
                          return ErrorScreen(
                            key: const Key('cups-error'),
                            message: localizedErrorMessage(l10n, code),
                            onRetry: () => context.read<CupsCubit>().load(),
                          );
                        }
                        return Center(
                          child: CircularProgressIndicator(
                            key: const Key('cups-loading'),
                            color: AppColors.primary,
                          ),
                        );
                      }
                      return RefreshIndicator(
                        onRefresh: _refresh,
                        child: _List(data: data, onOpen: _open),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _List extends StatelessWidget {
  const _List({required this.data, required this.onOpen});

  final MyCups data;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);

    Widget header(String text) => Padding(
      padding: EdgeInsetsDirectional.only(
        top: tokens.spacing.lg,
        bottom: tokens.spacing.sm,
      ),
      child: Text(
        text,
        style: TextStyle(
          color: colors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
    );

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 32),
      children: [
        if (data.isEmpty)
          Padding(
            padding: EdgeInsetsDirectional.only(top: tokens.spacing.xl),
            child: Column(
              key: const Key('cups-empty'),
              children: [
                Icon(
                  Icons.emoji_events_outlined,
                  size: 48,
                  color: colors.textMuted,
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.cupsEmptyTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.cupsEmptyBody,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: colors.textMuted, fontSize: 14),
                ),
              ],
            ),
          ),
        if (data.running.isNotEmpty) ...[
          header(l10n.cupsRunningTitle),
          for (final cup in data.running)
            CupCard(cup: cup, onOpen: () => onOpen(cup.id)),
        ],
        if (data.finished.isNotEmpty) ...[
          header(l10n.cupsFinishedTitle),
          for (final cup in data.finished)
            CupCard(cup: cup, onOpen: () => onOpen(cup.id)),
        ],
      ],
    );
  }
}
