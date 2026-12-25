import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';

const _chipPadding = 4.0;

/// Four equal chips with the full text ("5 minutes"): how long the hints
/// phase of a round lasts. This is the room's `roundDuration`. Where the text
/// does not fit four across they become two rows of two.
class HintTimeChips extends StatelessWidget {
  const HintTimeChips({
    super.key,
    required this.selectedSeconds,
    required this.onChanged,
    this.enabled = true,
  });

  final int selectedSeconds;
  final ValueChanged<int> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final gap = GameTokens.of(context).spacing.sm;
    final options = RoomSetupLimits.hintSecondsOptions;
    final style = _style(context);
    final texts = [
      for (final seconds in options) context.l10n.hintTimeFull(seconds ~/ 60),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final fourAcross = (constraints.maxWidth - 3 * gap) / 4;
        final widest = _widest(context, texts, style);
        final perRow = widest + 2 * _chipPadding <= fourAcross ? 4 : 2;
        final chips = [
          for (var i = 0; i < options.length; i++)
            _chip(context, options[i], texts[i], style),
        ];
        return Column(
          children: [
            for (var start = 0; start < chips.length; start += perRow) ...[
              if (start > 0) SizedBox(height: gap),
              Row(
                children: [
                  for (var i = start; i < start + perRow; i++) ...[
                    if (i > start) SizedBox(width: gap),
                    Expanded(child: chips[i]),
                  ],
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  TextStyle _style(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 15);

  double _widest(BuildContext context, List<String> texts, TextStyle style) {
    var widest = 0.0;
    for (final text in texts) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: style),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
        maxLines: 1,
      )..layout();
      if (painter.width > widest) widest = painter.width;
      painter.dispose();
    }
    return widest;
  }

  Widget _chip(
    BuildContext context,
    int seconds,
    String text,
    TextStyle style,
  ) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final selected = selectedSeconds == seconds;
    void choose() => onChanged(seconds);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      enabled: enabled,
      label: text,
      excludeSemantics: true,
      onTap: enabled ? choose : null,
      child: Material(
        color: selected ? tokens.primaryFace : colors.surface,
        borderRadius: BorderRadius.circular(tokens.radius.sm + 4),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('hint-chip-$seconds'),
          onTap: enabled ? choose : null,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: _chipPadding),
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: style.copyWith(
                    color: selected ? tokens.primaryOn : colors.textPrimary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
