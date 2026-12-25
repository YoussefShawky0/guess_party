import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/shimmer.dart';

import 'category_catalog.dart';

class CategoryTableCard extends StatelessWidget {
  const CategoryTableCard({
    super.key,
    required this.status,
    required this.choice,
    required this.cacheWidth,
    required this.scale,
    required this.slide,
    required this.onRetry,
    this.failureMessage,
  });

  final CategoriesStatus status;
  final CategoryChoice? choice;
  final int cacheWidth;
  final double scale;
  final double slide;
  final VoidCallback? onRetry;
  final String? failureMessage;

  @override
  Widget build(BuildContext context) {
    return Transform.translate(
      offset: Offset(slide * 30 * scale, 0),
      child: Transform.rotate(
        angle: (-2 - slide * 5) * math.pi / 180,
        child: FittedBox(
          child: Container(
            width: 164,
            height: 216,
            decoration: BoxDecoration(
              color: AppColorsTheme.light.inputFill,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: CrewSceneColors.ink, width: 6),
            ),
            child: switch (status) {
              CategoriesStatus.ready => _drawing(context),
              CategoriesStatus.loading => _loading(context),
              CategoriesStatus.failed ||
              CategoriesStatus.empty => _problem(context),
            },
          ),
        ),
      ),
    );
  }

  Widget _drawing(BuildContext context) {
    final selected = choice;
    if (selected == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Column(
        children: [
          Image.asset(
            selected.picture,
            width: 116,
            height: 116,
            cacheWidth: cacheWidth,
            excludeFromSemantics: true,
          ),
          const SizedBox(height: 6),
          Expanded(child: _CardName(selected.label)),
        ],
      ),
    );
  }

  Widget _loading(BuildContext context) {
    return Semantics(
      key: const Key('categories-loading'),
      container: true,
      label: context.l10n.createBlockedCategories,
      excludeSemantics: true,
      child: Theme(
        data: Theme.of(context).copyWith(extensions: [AppColorsTheme.light]),
        child: Shimmer(
          label: '',
          child: const Padding(
            padding: EdgeInsets.only(top: 20),
            child: Column(
              children: [
                ShimmerBlock(width: 100, height: 100, radius: 50),
                SizedBox(height: 22),
                ShimmerBlock(width: 104, height: 22, radius: 9),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _problem(BuildContext context) {
    final l10n = context.l10n;
    final message = status == CategoriesStatus.empty
        ? l10n.createCategoriesEmpty
        : failureMessage ?? l10n.categoriesLoadFailed;
    return Padding(
      key: const Key('categories-problem'),
      padding: const EdgeInsets.all(10),
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                primary: false,
                physics: onRetry == null
                    ? const NeverScrollableScrollPhysics()
                    : null,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textDark,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            height: 48 / math.min(scale, 1),
            width: double.infinity,
            child: TextButton(
              key: const Key('categories-retry'),
              onPressed: onRetry,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryDark,
                splashFactory: MediaQuery.disableAnimationsOf(context)
                    ? NoSplash.splashFactory
                    : null,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(l10n.retry)),
            ),
          ),
        ],
      ),
    );
  }
}

class _CardName extends StatelessWidget {
  const _CardName(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge!.copyWith(
      fontSize: 22,
      height: 1.2,
      fontWeight: FontWeight.w800,
      fontVariations: const [FontVariation('wght', 800)],
      color: AppColors.textDark,
    );
    return LayoutBuilder(
      builder: (context, bounds) {
        var size = MediaQuery.textScalerOf(context).scale(style.fontSize!);
        final painter = TextPainter(
          textDirection: Directionality.of(context),
          textAlign: TextAlign.center,
          maxLines: 2,
        );
        while (true) {
          painter.text = TextSpan(
            text: label,
            style: style.copyWith(fontSize: size),
          );
          painter.layout(maxWidth: bounds.maxWidth);
          if ((!painter.didExceedMaxLines &&
                  painter.height <= bounds.maxHeight) ||
              size <= 1) {
            break;
          }
          size *= .9;
        }
        painter.dispose();
        return Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textScaler: TextScaler.noScaling,
          style: style.copyWith(fontSize: size),
        );
      },
    );
  }
}
