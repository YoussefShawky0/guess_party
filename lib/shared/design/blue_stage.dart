import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/theme/app_theme.dart';

class BlueStage extends StatelessWidget {
  const BlueStage({super.key, required this.bottomRadius, required this.child});

  final double bottomRadius;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Keeping the annotation on the stage lets the viewport scroll it away.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.systemBars(Theme.of(context), onColour: true),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            transform: GradientRotation(rtl ? math.pi / 9 : -math.pi / 9),
            stops: const [0, .6, 1],
            colors: const [
              AppColors.primaryLight,
              AppColors.stageTalk,
              AppColors.stageBlueDeep,
            ],
          ),
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(bottomRadius),
          ),
        ),
        child: child,
      ),
    );
  }
}
