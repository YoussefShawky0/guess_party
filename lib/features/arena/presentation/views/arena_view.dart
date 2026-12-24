import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/challenges/presentation/cubit/challenges_cubit.dart';
import 'package:guess_party/features/cups/presentation/cubit/cups_cubit.dart';
import 'package:guess_party/features/cups/presentation/views/widgets/cup_entry_sheets.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';

import 'widgets/arena_cups.dart';
import 'widgets/arena_section_status.dart';
import 'widgets/weekly_card.dart';

class ArenaView extends StatefulWidget {
  const ArenaView({super.key});

  @override
  State<ArenaView> createState() => _ArenaViewState();
}

class _ArenaViewState extends State<ArenaView> {
  Future<void> _refresh() async {
    final challenges = context.read<ChallengesCubit>();
    final cups = context.read<CupsCubit>();
    await Future.wait([challenges.load(), cups.load()]);
    if (!mounted) return;
    final error = challenges.state.loadError ?? cups.state.loadError;
    if (error != null) {
      _showMessage(localizedErrorMessage(context.l10n, error), earned: false);
    }
  }

  Future<void> _openCup(String id) async {
    final cups = context.read<CupsCubit>();
    await context.push<void>(AppRoutes.cup(id));
    if (!mounted) return;
    unawaited(cups.load());
  }

  Future<void> _enterCup({required bool create}) async {
    final cups = context.read<CupsCubit>();
    final showSheet = create ? showCreateCupSheet : showJoinCupSheet;
    final id = await showSheet(context: context, cubit: cups);
    if (!mounted || id == null) return;
    await _openCup(id);
  }

  void _showMessage(String message, {required bool earned}) {
    final messenger = ScaffoldMessenger.of(context);
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    if (earned) messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.radius.md),
          side: BorderSide(color: colors.cardBorder),
        ),
        duration: Duration(seconds: earned ? 3 : 4),
        content: Row(
          children: [
            if (earned) ...[
              const FeatureIcon(GameFeature.shield, size: 24),
              SizedBox(width: tokens.spacing.md),
            ],
            Expanded(
              child: Text(
                message,
                style: Theme.of(context).textTheme.labelLarge!.copyWith(
                  color: colors.textPrimary,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final titleStyle = Theme.of(
      context,
    ).textTheme.headlineSmall!.copyWith(color: colors.textPrimary);
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: ModalRoute.canPopOf(context) == true
            ? const BackButton()
            : null,
        title: Text(l10n.arenaTitle, style: titleStyle),
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
      ),
      body: SafeArea(
        top: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsetsDirectional.fromSTEB(
              tokens.spacing.lg,
              tokens.spacing.sm,
              tokens.spacing.lg,
              tokens.spacing.xxl,
            ),
            children: [
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      BlocConsumer<ChallengesCubit, ChallengesState>(
                        listenWhen: (previous, current) =>
                            current.announcement != null &&
                            current.announcement?.id !=
                                previous.announcement?.id,
                        listener: (context, state) => _showMessage(
                          l10n.challengesCompleted(
                            state.announcement!.keys.length,
                          ),
                          earned: true,
                        ),
                        builder: (context, state) {
                          final data = state.data;
                          return data != null
                              ? WeeklyCard(data: data)
                              : ArenaSectionStatus(
                                  title: l10n.challengesTitle,
                                  error: state.isLoading
                                      ? null
                                      : state.loadError,
                                  errorKey: const Key('challenges-error'),
                                  loadingKey: const Key('challenges-loading'),
                                  onRetry: context.read<ChallengesCubit>().load,
                                );
                        },
                      ),
                      SizedBox(height: tokens.spacing.xl),
                      Semantics(
                        header: true,
                        child: Text(l10n.cupsTitle, style: titleStyle),
                      ),
                      SizedBox(height: tokens.spacing.sm),
                      BlocBuilder<CupsCubit, CupsState>(
                        builder: (context, state) => ArenaCups(
                          state: state,
                          onRetry: context.read<CupsCubit>().load,
                          onOpen: _openCup,
                          onCreate: () => _enterCup(create: true),
                          onJoin: () => _enterCup(create: false),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
