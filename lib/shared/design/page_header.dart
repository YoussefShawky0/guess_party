import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// The title row of a pushed page: a round back button at the start, the
/// title in the middle and an optional [trailing] widget at the end.
class PageHeader extends StatelessWidget {
  const PageHeader({
    super.key,
    required this.title,
    this.trailing,
    this.buttonColor,
    this.onBack,
  });

  final String title;

  /// Sits at the end. Keep it at most 44 px wide: it is balanced by an empty
  /// box of that width on the other side.
  final Widget? trailing;

  /// Face of the back button. Defaults to the card colour of the theme.
  final Color? buttonColor;

  /// Defaults to popping the current route.
  final VoidCallback? onBack;

  static const double _tapSize = 44;
  static const double _faceSize = 40;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final label = MaterialLocalizations.of(context).backButtonTooltip;
    final back = onBack ?? () => Navigator.of(context).maybePop();

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 20, 16, 8),
      child: Row(
        children: [
          Tooltip(
            message: label,
            child: Semantics(
              button: true,
              label: label,
              excludeSemantics: true,
              onTap: back,
              child: SizedBox(
                width: _tapSize,
                height: _tapSize,
                child: Center(
                  child: Material(
                    color: buttonColor ?? colors.surface,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const Key('page-header-back'),
                      onTap: back,
                      child: SizedBox(
                        width: _faceSize,
                        height: _faceSize,
                        child: Icon(
                          Icons.arrow_back,
                          size: 20,
                          color: colors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontSize: 19,
                  color: colors.textPrimary,
                ),
              ),
            ),
          ),
          SizedBox(
            width: _tapSize,
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: trailing,
            ),
          ),
        ],
      ),
    );
  }
}
