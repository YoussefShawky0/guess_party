import 'package:flutter/material.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_text_width.dart';
import 'package:guess_party/shared/design/soft_text.dart';

const double kSettingsTileGap = 11;

TextStyle _title(BuildContext context) =>
    Theme.of(context).textTheme.titleLarge ?? const TextStyle();

/// Style of a toggle tile's title. Measured and drawn from the same function.
TextStyle settingsTileTitleStyle(BuildContext context) => _title(
  context,
).copyWith(fontSize: 18, fontWeight: FontWeight.w800, height: 1.2);

TextStyle settingsTileStateStyle(BuildContext context) =>
    softText(context, size: 14);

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
  return labels.every(
    (label) => settingsTextWidth(context, label.$1, label.$2) <= available,
  );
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
