import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:guess_party/core/constants/app_colors.dart';

import 'ambient_loop.dart';

class Shimmer extends StatelessWidget {
  const Shimmer({super.key, required this.child, required this.label});

  final Widget child;
  final String label;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final direction = Directionality.of(context);
    final colors = AppColors.of(context);
    final tint = Colors.white.withValues(
      alpha: colors.surface.computeLuminance() < 0.2 ? 0.18 : 0.65,
    );
    final edge = tint.withValues(alpha: 0);

    return Semantics(
      container: true,
      liveRegion: true,
      label: label,
      excludeSemantics: true,
      child: RepaintBoundary(
        child: reduceMotion
            ? child
            : AmbientLoop(
                duration: const Duration(milliseconds: 1400),
                builder: (context, animation) => _ShimmerMask(
                  animation: animation,
                  shaderCallback: (bounds) {
                    final progress = direction == TextDirection.ltr
                        ? animation.value
                        : 1 - animation.value;
                    final halfBand = bounds.width * 0.22;
                    final center =
                        progress * (bounds.width + 2 * halfBand) - halfBand;
                    return LinearGradient(
                      colors: [edge, tint, edge],
                    ).createShader(
                      Rect.fromLTRB(
                        center - halfBand,
                        0,
                        center + halfBand,
                        bounds.height,
                      ),
                    );
                  },
                  child: child,
                ),
              ),
      ),
    );
  }
}

class ShimmerBlock extends StatelessWidget {
  const ShimmerBlock({super.key, this.width, this.height, this.radius = 0});

  final double? width;
  final double? height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.of(context).surface,
          borderRadius: BorderRadius.circular(radius),
        ),
      ),
    );
  }
}

class _ShimmerMask extends SingleChildRenderObjectWidget {
  const _ShimmerMask({
    required this.animation,
    required this.shaderCallback,
    required super.child,
  });

  final Animation<double> animation;
  final ShaderCallback shaderCallback;

  @override
  _RenderShimmerMask createRenderObject(BuildContext context) =>
      _RenderShimmerMask(animation, shaderCallback);

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderShimmerMask renderObject,
  ) {
    renderObject.shaderCallback = shaderCallback;
  }
}

class _RenderShimmerMask extends RenderShaderMask {
  _RenderShimmerMask(this.animation, ShaderCallback shaderCallback)
    : super(shaderCallback: shaderCallback, blendMode: BlendMode.srcATop);

  final Animation<double> animation;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    animation.addListener(markNeedsPaint);
  }

  @override
  void detach() {
    animation.removeListener(markNeedsPaint);
    super.detach();
  }
}
