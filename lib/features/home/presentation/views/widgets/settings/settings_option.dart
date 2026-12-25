import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_tile_layout.dart';

/// One choice of a mutually exclusive group: a pill, or a tile with a small
/// [preview] above its name. The chosen one gets a 3 px gold border painted
/// inward, so choosing never moves anything.
class SettingsOption extends StatelessWidget {
  const SettingsOption({
    required this.label,
    required this.selected,
    required this.onTap,
    this.preview,
    this.stacked = false,
    super.key,
  });

  /// Space the tile keeps around its label, for the fit measurement.
  static const double padding = 7;
  static const double _pillPadding = 12;
  static const double _previewWidth = 84;

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget? preview;

  /// Full-width row: the preview sits beside the name instead of above it.
  final bool stacked;

  /// Horizontal room the label loses, for the fit measurement.
  static double labelInset({required bool pill}) =>
      (pill ? _pillPadding : padding) * 2;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final pill = preview == null;
    final text = Text(
      label,
      textAlign: stacked && !pill ? TextAlign.start : TextAlign.center,
      style: settingsOptionStyle(context).copyWith(color: colors.textPrimary),
    );

    final Widget body;
    if (pill) {
      body = ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: _pillPadding,
            vertical: 7,
          ),
          child: Center(child: text),
        ),
      );
    } else if (stacked) {
      body = Padding(
        padding: const EdgeInsets.all(padding),
        child: Row(
          children: [
            SizedBox(width: _previewWidth, child: preview),
            const SizedBox(width: 12),
            Expanded(child: text),
          ],
        ),
      );
    } else {
      body = Padding(
        padding: const EdgeInsets.fromLTRB(padding, padding, padding, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [preview!, const SizedBox(height: 5), text],
        ),
      );
    }

    final tile = DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          width: 3,
          color: selected ? tokens.reward.gold : Colors.transparent,
        ),
      ),
      child: Material(
        color: dark ? colors.surface : colors.inputFill,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: body),
      ),
    );

    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: label,
      onTap: onTap,
      excludeSemantics: true,
      // The 40 px pill sits in a 48 px tap area.
      child: pill
          ? GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: tile,
              ),
            )
          : tile,
    );
  }
}

/// A section title (a header for screen readers) above its choices.
class SettingsOptionSection extends StatelessWidget {
  const SettingsOptionSection({
    required this.title,
    required this.child,
    this.titleGap = 8,
    super.key,
  });

  final String title;
  final Widget child;
  final double titleGap;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(2, 16, 2, titleGap),
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontSize: 17,
                color: AppColors.of(context).textPrimary,
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
