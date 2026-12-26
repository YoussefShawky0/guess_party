import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/wave_backdrop.dart';

import 'phase_strip.dart';

/// Layout of every round screen: a coloured [stage] on top, a [body] that
/// scrolls when it is too tall, and one [action] fixed at the bottom.
class RoundLayout extends StatelessWidget {
  const RoundLayout({
    super.key,
    required this.stage,
    required this.body,
    this.action,
  });

  final Widget stage;
  final Widget body;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    return Column(
      children: [
        Expanded(
          // Stage and body scroll together: on a small phone with large text
          // the stage alone can be taller than the screen.
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                stage,
                Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: Padding(
                      padding: EdgeInsets.all(spacing.lg),
                      child: body,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (action != null)
          SafeArea(
            top: false,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  spacing.lg,
                  spacing.sm,
                  spacing.lg,
                  spacing.lg,
                ),
                child: action,
              ),
            ),
          ),
      ],
    );
  }
}

/// The coloured top of a round screen. The colour tells the group which phase
/// they are in from across the table. It also replaces the app bar.
class RoundStage extends StatelessWidget {
  const RoundStage({
    super.key,
    required this.color,
    required this.title,
    required this.onLeave,
    this.trailing,
    this.step,
    this.child,
    this.waveColor,
  });

  /// Ignored while [waveColor] is set.
  final Color color;

  /// When set, a moving wavy gradient in this colour replaces the flat
  /// [color], behind the whole stage including the status bar.
  final Color? waveColor;
  final String title;
  final VoidCallback onLeave;

  /// Shown at the end of the title row, for example the small timer.
  final Widget? trailing;

  /// 1 to 4: shows the [PhaseStrip] under the title row.
  final int? step;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final tokens = GameTokens.of(context);
    final content = SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          tokens.spacing.lg,
          tokens.spacing.md,
          tokens.spacing.lg,
          tokens.spacing.xl,
        ),
        child: DefaultTextStyle.merge(
          style: const TextStyle(color: Colors.white),
          child: Column(
            children: [
              Row(
                children: [
                  _LeaveButton(onPressed: onLeave),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: tokens.spacing.sm,
                      ),
                      child: Semantics(
                        header: true,
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(color: Colors.white, fontSize: 20),
                        ),
                      ),
                    ),
                  ),
                  // Same width as the button, so the title stays centred.
                  trailing ?? const SizedBox(width: _LeaveButton.size),
                ],
              ),
              if (step != null) ...[
                SizedBox(height: tokens.spacing.md),
                PhaseStrip(step: step!),
              ],
              if (child != null) ...[
                SizedBox(height: tokens.spacing.lg),
                child!,
              ],
            ],
          ),
        ),
      ),
    );
    const corners = BorderRadius.vertical(bottom: Radius.circular(32));
    final waveColor = this.waveColor;
    // The backdrop sits outside the SafeArea, so it also fills the status bar.
    if (waveColor != null) {
      return ClipRRect(
        borderRadius: corners,
        child: WaveBackdrop(
          color: waveColor,
          child: SizedBox(width: double.infinity, child: content),
        ),
      );
    }
    return AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : tokens.motion.base,
      width: double.infinity,
      decoration: BoxDecoration(color: color, borderRadius: corners),
      child: content,
    );
  }
}

class _LeaveButton extends StatelessWidget {
  const _LeaveButton({required this.onPressed});

  static const double size = 48;

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: const Key('round-leave'),
      onPressed: onPressed,
      tooltip: context.l10n.leave,
      icon: const Icon(Icons.arrow_back),
      style: IconButton.styleFrom(
        backgroundColor: AppColors.background.withValues(alpha: 0.45),
        foregroundColor: Colors.white,
        fixedSize: const Size.square(size),
      ),
    );
  }
}

/// A round screen with nothing to play yet (loading, an error, no players):
/// the stage keeps the leave button in reach above a plain [child].
class RoundStatusLayout extends StatelessWidget {
  const RoundStatusLayout({
    super.key,
    required this.title,
    required this.onLeave,
    required this.child,
  });

  final String title;
  final VoidCallback onLeave;
  final Widget child;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      RoundStage(color: AppColors.stageTalk, title: title, onLeave: onLeave),
      Expanded(child: child),
    ],
  );
}
