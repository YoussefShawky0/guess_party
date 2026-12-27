import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/rewards/presentation/views/widgets/frame_tile.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/name_color.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// "Your name colour": the normal colour and the gold one. Gold is locked
/// until step 10 of the month road. Without [onChoose] nothing can be chosen.
class NameColorChoice extends StatelessWidget {
  const NameColorChoice({
    super.key,
    required this.current,
    required this.ownsGold,
    required this.onChoose,
  });

  final NameColor current;
  final bool ownsGold;
  final ValueChanged<NameColor>? onChoose;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final surface = AppColors.of(context).surface;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 10,
          children: [
            Expanded(
              child: _Card(
                key: const Key('name-color-none'),
                label: l10n.seasonNameColorNormal,
                caption: current == NameColor.none
                    ? l10n.framesInUse
                    : l10n.badgeYours,
                labelColor: AppColors.of(context).textPrimary,
                selected: current == NameColor.none,
                onTap: onChoose == null || current == NameColor.none
                    ? null
                    : () => onChoose!(NameColor.none),
              ),
            ),
            Expanded(
              child: _Card(
                key: const Key('name-color-gold'),
                label: l10n.seasonNameColorGold,
                caption: !ownsGold
                    ? l10n.seasonStep10
                    : current == NameColor.gold
                    ? l10n.framesInUse
                    : l10n.badgeYours,
                spoken: ownsGold
                    ? null
                    : '${l10n.framesLocked}, ${l10n.seasonStep10}',
                labelColor: NameColor.gold.on(surface)!,
                selected: current == NameColor.gold,
                locked: !ownsGold,
                onTap:
                    onChoose == null || !ownsGold || current == NameColor.gold
                    ? null
                    : () => onChoose!(NameColor.gold),
              ),
            ),
            const Expanded(child: SizedBox.shrink()),
          ],
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  const _Card({
    super.key,
    required this.label,
    required this.caption,
    required this.labelColor,
    required this.selected,
    required this.onTap,
    this.spoken,
    this.locked = false,
  });

  final String label;
  final String caption;
  final String? spoken;
  final Color labelColor;
  final bool selected;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(20);
    return Semantics(
      button: onTap != null,
      enabled: onTap != null,
      selected: selected,
      label: '$label, ${spoken ?? caption}',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: colors.surface,
        borderRadius: radius,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Ink(
            decoration: selected
                ? BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: frameGold(context), width: 3),
                  )
                : null,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 16, 6, 12),
              child: Opacity(
                opacity: locked ? .6 : 1,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  spacing: 4,
                  children: [
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      style: softText(
                        context,
                        size: 18,
                        weight: 800,
                        color: labelColor,
                      ),
                    ),
                    Text(
                      caption,
                      textAlign: TextAlign.center,
                      style: softText(
                        context,
                        size: 13,
                        color: colors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
