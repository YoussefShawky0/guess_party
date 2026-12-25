import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/design/game_tokens.dart';

/// Height of [text] in [style] at the real text scale, wrapped to [width].
double measureTextHeight(
  BuildContext context,
  String text,
  TextStyle style,
  double width,
) {
  final painter = TextPainter(
    text: TextSpan(
      text: text,
      style: DefaultTextStyle.of(context).style.merge(style),
    ),
    textDirection: Directionality.of(context),
    textScaler: MediaQuery.textScalerOf(context),
    locale: Localizations.maybeLocaleOf(context),
  )..layout(maxWidth: math.max(width, 1));
  final height = painter.height;
  painter.dispose();
  return height;
}

/// The title and help line under the table. The caller measures both styles
/// for its height budget, so it passes the very same ones in.
class TalkCaption extends StatelessWidget {
  const TalkCaption({
    super.key,
    required this.gap,
    required this.title,
    required this.help,
    required this.titleStyle,
    required this.helpStyle,
    required this.after,
  });

  /// Space above the title.
  final double gap;

  /// Space under the help line.
  final double after;
  final String title;
  final String help;
  final TextStyle titleStyle;
  final TextStyle helpStyle;

  @override
  Widget build(BuildContext context) {
    final spacing = GameTokens.of(context).spacing;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(height: gap),
          Semantics(
            header: true,
            child: Text(title, textAlign: TextAlign.center, style: titleStyle),
          ),
          SizedBox(height: spacing.xs),
          Text(help, textAlign: TextAlign.center, style: helpStyle),
          SizedBox(height: after),
        ],
      ),
    );
  }
}
