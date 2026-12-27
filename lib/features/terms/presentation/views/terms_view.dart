import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/terms_service.dart';
import 'package:guess_party/core/services/usage_consent_service.dart';
import 'package:guess_party/features/home/presentation/views/widgets/profile/guest_logout_dialog.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/account_deletion_dialog.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_group.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_row.dart';
import 'package:guess_party/features/terms/presentation/views/widgets/terms_decline_sheet.dart';
import 'package:guess_party/features/terms/presentation/views/widgets/terms_stage.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/crew_scene_art.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// The rules a player agrees to once, before anything else. Agreeing leaves
/// through the router's gate: it sends the player on to where they were going.
class TermsView extends StatefulWidget {
  const TermsView({
    required this.terms,
    required this.usageConsent,
    required this.session,
    required this.homeRepository,
    super.key,
  });

  final TermsService terms;
  final UsageConsentService usageConsent;
  final AuthSessionService session;
  final HomeRepository homeRepository;

  @override
  State<TermsView> createState() => _TermsViewState();
}

class _TermsViewState extends State<TermsView> {
  /// Starts from the choice already made in Settings; off when never asked.
  late bool _usage = widget.usageConsent.agreed;
  bool _agreeing = false;
  bool _sheetOpen = false;

  Future<void> _agree() async {
    if (_agreeing) return;
    _agreeing = true;
    try {
      await widget.usageConsent.choose(agreed: _usage);
      await widget.terms.accept();
    } finally {
      _agreeing = false;
    }
  }

  Future<void> _decline() async {
    if (_sheetOpen) return;
    _sheetOpen = true;
    final DeclineChoice? choice;
    try {
      choice = await showTermsDeclineSheet(
        context,
        hasAccount: widget.session.currentUserId != null,
      );
    } finally {
      _sheetOpen = false;
    }
    if (!mounted) return;
    switch (choice) {
      case DeclineChoice.signOut:
        await _signOut();
      case DeclineChoice.deleteAccount:
        await confirmAccountDeletion(
          context: context,
          deleteAccount: widget.homeRepository.deleteAccount,
        );
      case DeclineChoice.back || null:
        break;
    }
  }

  /// Signing out takes the player to the sign-in screen by itself (the app's
  /// auth coordinator reacts to the session).
  Future<void> _signOut() async {
    if (widget.session.isAnonymous) {
      final choice = await showGuestLogoutDialog(context);
      // Securing the account needs the rules first: stay here.
      if (!mounted || choice != GuestLogoutChoice.logOut) return;
    }
    final result = await widget.homeRepository.signOut();
    if (!mounted) return;
    result.fold(
      (failure) => ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, failure.code),
      ),
      (_) {},
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    return PopScope(
      // Back must not slip past the gate: it asks the same question.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_decline());
      },
      child: Scaffold(
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? CrewSceneColors.nightSky
            : colors.background,
        body: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const TermsStage(),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 16, 18, 0),
                        child: Column(
                          children: [
                            SettingsGroup(
                              rows: [
                                _RuleRow(
                                  GameFeature.friends,
                                  l10n.rulesPointJokes,
                                ),
                                _RuleRow(
                                  GameFeature.shield,
                                  l10n.rulesPointHarass,
                                ),
                                _RuleRow(
                                  GameFeature.lock,
                                  l10n.rulesPointDetails,
                                ),
                                _RuleRow(
                                  GameFeature.mask,
                                  l10n.rulesPointSuspend,
                                ),
                              ],
                            ),
                            TextButton(
                              key: const Key('terms-read-full'),
                              style: TextButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: () => context.push(AppRoutes.rules),
                              child: Semantics(
                                link: true,
                                child: Text(
                                  l10n.rulesReadFull,
                                  textAlign: TextAlign.center,
                                  style:
                                      softText(
                                        context,
                                        size: 15.5,
                                        weight: 600,
                                        color: colors.textMuted,
                                      ).copyWith(
                                        decoration: TextDecoration.underline,
                                        decorationColor: colors.textMuted,
                                      ),
                                ),
                              ),
                            ),
                            SettingsGroup(
                              rows: [
                                SettingsRow(
                                  key: const Key('terms-usage-switch'),
                                  title: l10n.usageDataTitle,
                                  subtitle: l10n.rulesUsageSubtitle,
                                  icon: GameFeature.stats,
                                  switchValue: _usage,
                                  onTap: () => setState(() => _usage = !_usage),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const Spacer(),
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: SafeArea(
                        top: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(18, 10, 18, 12),
                          child: Column(
                            children: [
                              GameButton(
                                key: const Key('terms-agree'),
                                label: l10n.rulesAgree,
                                fontSize: 21,
                                onPressed: () => unawaited(_agree()),
                              ),
                              TextButton(
                                key: const Key('terms-decline'),
                                style: TextButton.styleFrom(
                                  minimumSize: const Size(48, 48),
                                ),
                                onPressed: () => unawaited(_decline()),
                                child: Text(
                                  l10n.rulesDecline,
                                  textAlign: TextAlign.center,
                                  style: softText(
                                    context,
                                    size: 16,
                                    weight: 600,
                                    color: colors.textMuted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One promise of the rules: a drawing and a line. Not tappable.
class _RuleRow extends StatelessWidget {
  const _RuleRow(this.icon, this.text);

  final GameFeature icon;
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 11),
    child: Row(
      children: [
        FeatureIcon(icon, size: 30),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: softText(
              context,
              size: 17,
              weight: 700,
              color: AppColors.of(context).textPrimary,
            ).copyWith(height: 1.3),
          ),
        ),
      ],
    ),
  );
}
