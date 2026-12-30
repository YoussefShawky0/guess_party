import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/constants/support_contact.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';
import 'package:url_launcher/url_launcher.dart';

/// The full rules, always reachable: from the rules page and from Settings.
class RulesView extends StatelessWidget {
  const RulesView({super.key});

  /// Opened by a link with nothing behind it: go to the start instead.
  void _back(BuildContext context) =>
      context.canPop() ? context.pop() : context.go(AppRoutes.splash);

  /// Opens the mail app; with none, or if it fails, copies the address.
  Future<void> _writeToUs(BuildContext context) async {
    final copied = context.l10n.emailCopied;
    var opened = false;
    try {
      opened = await launchUrl(Uri(scheme: 'mailto', path: supportEmail));
    } catch (_) {}
    if (opened || !context.mounted) return;
    await Clipboard.setData(const ClipboardData(text: supportEmail));
    if (!context.mounted) return;
    ErrorSnackBar.showSuccess(context, copied);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final heading = dark ? AppColors.rewardGold : AppColors.buttonPrimaryEdge;
    final sections = [
      (l10n.rulesBannedTitle, l10n.rulesBannedBody),
      (l10n.rulesScopeTitle, l10n.rulesScopeBody),
      (l10n.rulesPrivacyTitle, l10n.rulesPrivacyBody),
      (l10n.rulesBotheredTitle, l10n.rulesBotheredBody),
      (l10n.rulesBreakersTitle, l10n.rulesBreakersBody),
      (l10n.rulesAgeTitle, l10n.rulesAgeBody),
      (l10n.rulesContactTitle, l10n.rulesContactBody),
    ];
    return Scaffold(
      // The drawing's night colour, the same as the splash, in the dark theme.
      backgroundColor: dark ? CrewSceneColors.nightSky : colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                PageHeader(
                  title: l10n.rulesFullTitle,
                  onBack: () => _back(context),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final (title, body) in sections) ...[
                          const SizedBox(height: 13),
                          Semantics(
                            header: true,
                            child: Text(
                              title,
                              style: softText(
                                context,
                                size: 19,
                                weight: 800,
                                color: heading,
                              ).copyWith(height: 1.35),
                            ),
                          ),
                          Text(
                            body,
                            style: softText(
                              context,
                              size: 15.5,
                              color: colors.textPrimary,
                            ).copyWith(height: 1.6),
                          ),
                        ],
                        Align(
                          alignment: AlignmentDirectional.centerStart,
                          // An address reads left to right in every language.
                          child: Directionality(
                            textDirection: TextDirection.ltr,
                            child: TextButton(
                              key: const Key('rules-email'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                padding: EdgeInsets.zero,
                              ),
                              onPressed: () => _writeToUs(context),
                              child: Semantics(
                                link: true,
                                child: Text(
                                  supportEmail,
                                  style:
                                      softText(
                                        context,
                                        size: 16,
                                        weight: 800,
                                        color: heading,
                                      ).copyWith(
                                        decoration: TextDecoration.underline,
                                        decorationColor: heading,
                                      ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                  child: GameButton(
                    key: const Key('rules-back'),
                    label: l10n.rulesBack,
                    fontSize: 21,
                    onPressed: () => _back(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
