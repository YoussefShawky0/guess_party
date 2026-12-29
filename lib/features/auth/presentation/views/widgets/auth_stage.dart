import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/room/domain/room_setup.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

const _crewHeights = [140.0, 166.0, 140.0];
const _crewAssets = [
  'assets/images/crew/round_look.png',
  'assets/images/crew/imposter_calm.png',
  'assets/images/crew/tall_look.png',
];

/// The blue top of the sign-in screen: the question, what the game is, and
/// the crew standing on the bottom edge. It reaches behind the status bar and
/// keeps the same blue in both themes.
class AuthStage extends StatelessWidget {
  const AuthStage({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final top = math.max(44.0, MediaQuery.paddingOf(context).top + 20);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Container(
        width: double.infinity,
        constraints: const BoxConstraints(minHeight: 330),
        padding: EdgeInsets.only(top: top),
        decoration: const BoxDecoration(
          color: AppColors.stageTalk,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.authStageTitle,
                      key: const Key('auth-brand-title'),
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineLarge!
                          .copyWith(
                            color: Colors.white,
                            fontSize: 38,
                            height: 1.25,
                          ),
                    ),
                  ),
                  Text(
                    l10n.authStageSubtitle(
                      RoomSetupLimits.minPlayers,
                      RoomSetupLimits.maxPlayers,
                    ),
                    textAlign: TextAlign.center,
                    style: softText(
                      context,
                      size: 14,
                      color: AppColors.secondaryLight,
                    ).copyWith(height: 1.55),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const _Crew(),
          ],
        ),
      ),
    );
  }
}

class _Crew extends StatelessWidget {
  const _Crew();

  @override
  Widget build(BuildContext context) => Semantics(
    label: context.l10n.appName,
    image: true,
    child: ExcludeSemantics(
      child: FittedBox(
        key: const Key('auth-figures'),
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          textDirection: TextDirection.ltr,
          children: [
            for (var i = 0; i < _crewAssets.length; i++)
              Image.asset(_crewAssets[i], height: _crewHeights[i]),
          ],
        ),
      ),
    ),
  );
}
