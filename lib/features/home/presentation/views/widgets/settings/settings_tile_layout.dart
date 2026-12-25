import 'package:flutter/material.dart';

const double kSettingsTileGap = 11;

TextStyle _title(BuildContext context) =>
    Theme.of(context).textTheme.titleLarge ?? const TextStyle();

/// Style of a toggle tile's title. Measured and drawn from the same function.
TextStyle settingsTileTitleStyle(BuildContext context) => _title(
  context,
).copyWith(fontSize: 18, fontWeight: FontWeight.w800, height: 1.2);

TextStyle settingsTileStateStyle(BuildContext context) => _title(
  context,
).copyWith(fontSize: 14, fontWeight: FontWeight.w600, height: 1.2);

TextStyle settingsOptionStyle(BuildContext context) => _title(
  context,
).copyWith(fontSize: 15, fontWeight: FontWeight.w700, height: 1.2);

/// Whether every label fits on one line in [available] pixels at the user's
/// real text size. Decides side by side or stacked, so there is no fixed
/// breakpoint to get wrong for a long translation or a large font.
bool settingsLabelsFit(
  BuildContext context,
  double available,
  List<(String, TextStyle)> labels,
) {
  final scaler = MediaQuery.textScalerOf(context);
  final direction = Directionality.of(context);
  final base = DefaultTextStyle.of(context).style;
  for (final (text, style) in labels) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: base.merge(style)),
      textDirection: direction,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    final width = painter.width;
    painter.dispose();
    if (width > available) return false;
  }
  return true;
}

/// Equal-width tiles side by side, or full-width rows one under the other.
class SettingsTileRow extends StatelessWidget {
  const SettingsTileRow({
    required this.sideBySide,
    required this.children,
    this.stackedGap = kSettingsTileGap,
    super.key,
  });

  final bool sideBySide;
  final List<Widget> children;
  final double stackedGap;

  @override
  Widget build(BuildContext context) {
    if (sideBySide) {
      return Row(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const SizedBox(width: kSettingsTileGap),
            Expanded(child: children[i]),
          ],
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(height: stackedGap),
          children[i],
        ],
      ],
    );
  }
}
