import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The blue top of the rules page: the title and the crew standing on its
/// bottom edge. The same blue in both themes, always with white text.
class TermsStage extends StatelessWidget {
  const TermsStage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final top = math.max(46.0, MediaQuery.paddingOf(context).top + 22);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        padding: EdgeInsets.only(top: top),
        decoration: const BoxDecoration(
          color: AppColors.stageTalk,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.rulesTitle,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge!
                          .copyWith(
                            color: Colors.white,
                            fontSize: 32,
                            height: 1.25,
                          ),
                    ),
                  ),
                  Text(
                    l10n.rulesSubtitle,
                    textAlign: TextAlign.center,
                    style: softText(
                      context,
                      size: 15,
                      color: AppColors.secondaryLight,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const _Crew(),
          ],
        ),
      ),
    );
  }
}

/// Drawn in the same order in both languages, like the approved picture.
class _Crew extends StatelessWidget {
  const _Crew();

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        textDirection: TextDirection.rtl,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Image.asset('assets/images/crew/round_calm.png', height: 140),
          const SizedBox(width: 2),
          Image.asset('assets/images/crew/imposter_calm.png', height: 164),
          const SizedBox(width: 2),
          Image.asset('assets/images/crew/tall_look.png', height: 140),
        ],
      ),
    ),
  );
}
