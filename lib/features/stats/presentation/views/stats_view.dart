import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/widgets/error_screen.dart';
import 'package:guess_party/features/rewards/presentation/own_frame_builder.dart';
import 'package:guess_party/features/stats/presentation/cubit/player_stats_cubit.dart';
import 'package:guess_party/features/stats/presentation/views/stats_player.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/badge_grid.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/stats_numbers.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/stats_secure_card.dart';
import 'package:guess_party/features/stats/presentation/views/widgets/stats_stage.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// Lifetime stats and badges. Needs a [PlayerStatsCubit] above it.
class StatsView extends StatelessWidget {
  const StatsView({
    super.key,
    this.isGuest = false,
    this.startAtBadges = false,
    this.player,
  });

  /// Guests see a card inviting them to secure their account.
  final bool isGuest;

  /// Opened from the Badges row of the Me page: scrolls to the badges once.
  final bool startAtBadges;

  /// Name and face for the blue stage. Null: the stage has only the title and
  /// the games line.
  final StatsPlayer? player;

  void _leave(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PlayerStatsCubit, PlayerStatsState>(
      builder: (context, state) {
        if (state is StatsFailed) {
          return ErrorScreen(
            message: localizedErrorMessage(context.l10n, state.code),
            onRetry: () => context.read<PlayerStatsCubit>().load(),
            onGoBack: () => _leave(context),
          );
        }
        return Scaffold(
          backgroundColor: AppColors.of(context).background,
          body: switch (state) {
            StatsLoaded() => _StatsBody(
              state: state,
              isGuest: isGuest,
              startAtBadges: startAtBadges,
              player: player,
              onBack: () => _leave(context),
            ),
            _ => SafeArea(
              child: Column(
                children: [
                  PageHeader(
                    title: context.l10n.statsTitle,
                    onBack: () => _leave(context),
                  ),
                  const Expanded(
                    child: Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          },
        );
      },
    );
  }
}

class _StatsBody extends StatelessWidget {
  const _StatsBody({
    required this.state,
    required this.isGuest,
    required this.startAtBadges,
    required this.onBack,
    this.player,
  });

  final StatsLoaded state;
  final bool isGuest;
  final bool startAtBadges;
  final StatsPlayer? player;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () => context.read<PlayerStatsCubit>().load(),
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.zero,
        children: [
          OwnFrameBuilder(
            builder: (context, frame) => StatsStage(
              stats: state.stats,
              player: player,
              frameId: frame,
              onBack: onBack,
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  18,
                  16,
                  18,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    StatsNumbers(stats: state.stats),
                    const SizedBox(height: 8),
                    Text(
                      context.l10n.statsOnlineOnlyNote,
                      key: const Key('stats-online-note'),
                      textAlign: TextAlign.center,
                      style: softText(context),
                    ),
                    const SizedBox(height: 20),
                    if (startAtBadges) const _ShowOnce(),
                    BadgeGrid(badges: state.badges),
                    if (isGuest) ...[
                      const SizedBox(height: 20),
                      const StatsSecureCard(),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scrolls the list to itself when it first appears.
class _ShowOnce extends StatefulWidget {
  const _ShowOnce();

  @override
  State<_ShowOnce> createState() => _ShowOnceState();
}

class _ShowOnceState extends State<_ShowOnce> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Scrollable.ensureVisible(context);
    });
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
