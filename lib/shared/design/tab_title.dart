import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// The big title at the top of a bottom-bar page. It scrolls with the page.
class TabTitle extends StatelessWidget {
  const TabTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(2, 18, 2, 12),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: Theme.of(context).textTheme.headlineSmall!.copyWith(
            color: AppColors.of(context).textPrimary,
            fontSize: 27,
            height: 1.25,
          ),
        ),
      ),
    );
  }
}
