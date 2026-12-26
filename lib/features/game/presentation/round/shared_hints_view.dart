import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/theme/app_theme.dart';
import 'package:guess_party/features/auth/domain/entities/player.dart';
import 'package:guess_party/features/game/domain/entities/round_info.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

import 'phase_strip.dart';
import 'round_countdown.dart';
import 'round_stage.dart';
import 'talk_table/crew_row.dart';
import 'talk_table/name_card.dart';
import 'talk_table/seat_layout.dart';
import 'talk_table/table_scene.dart';
import 'talk_table/talk_budget.dart';
import 'talk_table/talk_caption.dart';
import 'talk_table/talk_lamp.dart';

/// Shared-Device talk phase: one dark room with the players round a table.
/// The lamp over it shows the time; the crew peeks over the button.
class SharedHintsView extends StatefulWidget {
  const SharedHintsView({
    super.key,
    required this.round,
    required this.players,
    required this.totalRounds,
    required this.onLeave,
    required this.onFinishTalking,
    required this.onTimeUp,
    required this.onSecond,
  });

  final RoundInfo round;
  final List<Player> players;
  final int totalRounds;
  final VoidCallback onLeave;

  /// Called once, after the crew has ducked behind the button. A null value
  /// disables the button. When the returned future ends and this view is
  /// still on screen, the call failed and the crew comes back.
  final FutureOr<void> Function()? onFinishTalking;
  final VoidCallback onTimeUp;
  final ValueChanged<int> onSecond;

  @override
  State<SharedHintsView> createState() => _SharedHintsViewState();
}

class _SharedHintsViewState extends State<SharedHintsView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _duck;
  late final CurvedAnimation _hide;
  bool _busy = false;
  bool _crewShown = false;

  @override
  void initState() {
    super.initState();
    _duck = AnimationController(vsync: this, duration: const GameMotion().base);
    _hide = CurvedAnimation(
      parent: _duck,
      curve: Curves.easeIn,
      reverseCurve: Curves.easeOut,
    );
  }

  @override
  void dispose() {
    _hide.dispose();
    _duck.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    if (_busy || !mounted) return;
    _busy = true;
    if (_crewShown && !MediaQuery.disableAnimationsOf(context)) {
      await _duck.forward();
      if (!mounted) return;
    }
    try {
      // Read now: the parent may have disabled it while the crew ducked.
      await widget.onFinishTalking?.call();
    } finally {
      // The parent rebuilds on the next frame; if this view is still here
      // after it, the call failed.
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) {
        _busy = false;
        unawaited(_duck.reverse());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars(
        theme,
        onColour: true,
        bottom: AppColors.secondaryDark,
      ).copyWith(systemNavigationBarIconBrightness: Brightness.light),
      child: ColoredBox(
        color: AppColors.secondaryDark,
        child: Column(
          children: [
            Expanded(child: LayoutBuilder(builder: _scrollArea)),
            SafeArea(
              top: false,
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      GameTokens.of(context).spacing.lg,
                      0,
                      GameTokens.of(context).spacing.lg,
                      GameTokens.of(context).spacing.lg,
                    ),
                    child: GameButton(
                      label: context.l10n.roundFinishTalking,
                      onPressed: widget.onFinishTalking == null
                          ? null
                          : _finish,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _scrollArea(BuildContext context, BoxConstraints box) {
    final l10n = context.l10n;
    final spacing = GameTokens.of(context).spacing;
    final textTheme = Theme.of(context).textTheme;
    final width = box.maxWidth;
    final unit = math.min(width / kSceneUnits, 1.5);
    final count = widget.players.length;
    final cardScale = seatCardScale(count);

    final roundTitle = l10n.roundOf(
      widget.round.roundNumber,
      widget.totalRounds,
    );
    final roundTitleStyle = textTheme.titleLarge?.copyWith(
      color: Colors.white,
      fontSize: 20,
    );
    // Same arithmetic as the title row of [RoundStage].
    final titleRoom = width - 2 * spacing.lg - 2 * 48 - 2 * spacing.sm;
    final headerHeight =
        MediaQuery.paddingOf(context).top +
        spacing.md +
        spacing.md +
        PhaseStrip.heightOf(context) +
        math.max(
          48,
          measureTextHeight(context, roundTitle, roundTitleStyle!, titleRoom),
        );

    final layout = seatLayout(
      count: count,
      width: kSceneUnits * unit,
      cardHeight: nameCardHeight(context, unit: unit * cardScale),
      direction: Directionality.of(context),
    );

    final titleStyle = textTheme.headlineMedium?.copyWith(
      color: Colors.white,
      fontSize: 25,
    );
    final helpStyle = softText(
      context,
      size: 14,
      color: AppColors.textSecondary,
    );
    final textRoom = width - 2 * spacing.lg;
    final titleHeight = measureTextHeight(
      context,
      l10n.roundTalkTitle,
      titleStyle!,
      textRoom,
    );
    final helpHeight = measureTextHeight(
      context,
      l10n.roundTalkHelp,
      helpStyle,
      textRoom,
    );

    final budget = talkBudget(
      viewport: box.maxHeight,
      fixed:
          headerHeight + layout.height + titleHeight + spacing.xs + helpHeight,
      crew: (14 + kCrewStrip) * unit,
      tail: spacing.lg,
      minGap: spacing.md,
    );
    _crewShown = budget.showCrew;

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: headerHeight + layout.height,
            child: Stack(
              children: [
                // The room ends under the table, which is opaque there, so no
                // edge of it shows where the scene meets the floor.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: headerHeight + layout.tableY + 6 * unit,
                  child: const ColoredBox(color: AppColors.stageBlueDeep),
                ),
                Positioned(
                  top: headerHeight,
                  left: 0,
                  right: 0,
                  height: layout.height,
                  child: TableScene(
                    players: widget.players,
                    layout: layout,
                    lamp: RoundCountdown(
                      phaseEndTime: widget.round.phaseEndTime,
                      onTimeUp: widget.onTimeUp,
                      onSecond: widget.onSecond,
                      builder: (context, seconds) =>
                          TalkLamp(seconds: seconds, scale: layout.lampScale),
                    ),
                  ),
                ),
                // The stage's own bottom padding is not wanted here: the
                // cord starts right under the title row.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: headerHeight,
                  child: OverflowBox(
                    alignment: Alignment.topCenter,
                    minHeight: 0,
                    maxHeight: double.infinity,
                    child: RoundStage(
                      color: Colors.transparent,
                      title: roundTitle,
                      step: 2,
                      onLeave: widget.onLeave,
                    ),
                  ),
                ),
              ],
            ),
          ),
          TalkCaption(
            gap: budget.gap,
            title: l10n.roundTalkTitle,
            help: l10n.roundTalkHelp,
            titleStyle: titleStyle,
            helpStyle: helpStyle,
            after: budget.showCrew ? 14 * unit : spacing.lg,
          ),
          if (budget.showCrew) CrewRow(unit: unit, hide: _hide),
        ],
      ),
    );
  }
}
