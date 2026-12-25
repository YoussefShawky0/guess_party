import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.trailing,
    this.buttonColor,
    this.onBack,
  });

  final String title;
  final Widget? trailing;
  final Color? buttonColor;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 18, 16, 6),
      child: Stack(
        alignment: AlignmentDirectional.center,
        children: [
          Padding(
            padding: const EdgeInsetsDirectional.symmetric(horizontal: 54),
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall!.copyWith(
                  color: colors.textPrimary,
                  fontSize: 19,
                ),
              ),
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: SizedBox.square(
              dimension: 44,
              child: IconButton(
                key: const Key('page-header-back'),
                padding: EdgeInsets.zero,
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                onPressed: onBack ?? () => Navigator.maybePop(context),
                icon: Ink(
                  width: 40,
                  height: 40,
                  decoration: ShapeDecoration(
                    color: buttonColor ?? colors.surface,
                    shape: const CircleBorder(),
                  ),
                  child: Icon(
                    Icons.arrow_back_rounded,
                    color: colors.textPrimary,
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
          if (trailing != null)
            Align(alignment: AlignmentDirectional.centerEnd, child: trailing),
        ],
      ),
    );
  }
}
