import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/analytics_service.dart'
    show StoreSource;
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/services/update_service.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/account_deletion_dialog.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/game_settings_group.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/how_to_play_dialog.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_account_card.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_group.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_row.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/update_dialogs.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/feature_icon.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsView extends StatefulWidget {
  const SettingsView({
    required this.themeCubit,
    required this.localeCubit,
    required this.config,
    required this.homeRepository,
    this.storeService = const DisabledStoreService(),
    this.adConsent = const NoAdConsentService(),
    this.session,
    this.avatarId,
    super.key,
  });

  final ThemeCubit themeCubit;
  final LocaleCubit localeCubit;
  final AppConfig config;
  final HomeRepository homeRepository;

  /// The Store row shows unless the store is unavailable and nothing is owned.
  final StoreService storeService;

  /// The Ad privacy choices row shows only when Google says it is required.
  final AdConsentService adConsent;

  /// Who is signed in, for the account card. Defaults to the app's session;
  /// without any session there is no card.
  final AuthSessionService? session;

  /// The avatar saved on the account. Null or unknown: the default face.
  final String? avatarId;

  @override
  State<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<SettingsView> {
  static final Uri _developerUri = Uri.parse(
    'https://github.com/YoussefShawky0',
  );
  static final Uri _privacyPolicyUri = Uri.parse(
    'https://youssefshawky0.github.io/guess-party-privacy/',
  );

  late final AuthSessionService? _session =
      widget.session ??
      (GetIt.I.isRegistered<AuthSessionService>()
          ? GetIt.I<AuthSessionService>()
          : null);
  String _appVersion = '...';
  bool _privacyOptionsRequired = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAppVersion());
    unawaited(_loadPrivacyOptions());
  }

  Future<void> _loadPrivacyOptions() async {
    try {
      final required = await widget.adConsent.privacyOptionsRequired();
      if (mounted && required) setState(() => _privacyOptionsRequired = true);
    } catch (_) {
      // No row when Google cannot say.
    }
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) setState(() => _appVersion = info.version);
  }

  Future<void> _secureAccount() async {
    await context.push<void>(AppRoutes.accountUpgrade);
    // The account may have changed meanwhile: read it again.
    if (mounted) setState(() {});
  }

  void _open(Uri uri) =>
      unawaited(launchUrl(uri, mode: LaunchMode.externalApplication));

  @override
  Widget build(BuildContext context) {
    final session = _session;
    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                PageHeader(title: context.l10n.settings),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                    children: [
                      if (session != null) ...[
                        SettingsAccountCard(
                          session: session,
                          avatarId: widget.avatarId,
                          onSecure: () => unawaited(_secureAccount()),
                        ),
                        const SizedBox(height: 18),
                      ],
                      GameSettingsGroup(
                        themeCubit: widget.themeCubit,
                        localeCubit: widget.localeCubit,
                      ),
                      const SizedBox(height: 18),
                      _buildMoreGroup(),
                      const SizedBox(height: 16),
                      _DeleteAccountButton(
                        onPressed: () => confirmAccountDeletion(
                          context: context,
                          deleteAccount: widget.homeRepository.deleteAccount,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _Footer(
                        version: _appVersion,
                        onDeveloper: () => _open(_developerUri),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMoreGroup() {
    return StreamBuilder<StoreSnapshot>(
      stream: widget.storeService.changes,
      initialData: widget.storeService.current,
      builder: (context, snapshot) {
        final l10n = context.l10n;
        final store = snapshot.data ?? widget.storeService.current;
        final showStore =
            store.availability != StoreAvailability.unavailable ||
            store.owned.isNotEmpty;

        return SettingsGroup(
          title: l10n.settingsMoreGroup,
          rows: [
            SettingsRow(
              title: l10n.howToPlay,
              icon: GameFeature.gamepad,
              onTap: () => showHowToPlayDialog(context: context),
            ),
            if (showStore)
              SettingsRow(
                key: const Key('settings-store'),
                title: l10n.storeTitle,
                icon: GameFeature.store,
                onTap: () =>
                    context.push(AppRoutes.store, extra: StoreSource.settings),
              ),
            if (UpdateService.isSupported(widget.config))
              SettingsRow(
                title: l10n.checkForUpdates,
                icon: GameFeature.update,
                onTap: () => checkForUpdates(
                  context: context,
                  config: widget.config,
                  appVersion: _appVersion,
                ),
              ),
            if (_privacyOptionsRequired)
              SettingsRow(
                key: const Key('settings-ad-privacy'),
                title: l10n.adPrivacyChoices,
                icon: GameFeature.shield,
                onTap: () => unawaited(widget.adConsent.showPrivacyOptions()),
              ),
            SettingsRow(
              title: l10n.privacyPolicy,
              icon: GameFeature.lock,
              onTap: () => _open(_privacyPolicyUri),
            ),
          ],
        );
      },
    );
  }
}

/// Version and developer: two quiet lines under everything else.
class _Footer extends StatelessWidget {
  const _Footer({required this.version, required this.onDeveloper});

  final String version;
  final VoidCallback onDeveloper;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      children: [
        Text(
          '${l10n.appVersion} $version',
          textAlign: TextAlign.center,
          style: softText(context),
        ),
        InkWell(
          key: const Key('settings-developer'),
          borderRadius: BorderRadius.circular(12),
          onTap: onDeveloper,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 88),
            child: Center(
              child: Text(
                '${l10n.developer}: Youssef Shawky',
                textAlign: TextAlign.center,
                style: softText(context),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A quiet red text at the bottom: the risky action is never a loud button.
class _DeleteAccountButton extends StatelessWidget {
  const _DeleteAccountButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Red that reads on both backgrounds: lighter on dark, deeper on light.
    final red = dark ? AppColors.imposterCardIcon : AppColors.errorDark;

    return Center(
      child: TextButton(
        key: const Key('settings-delete-account'),
        onPressed: onPressed,
        style: TextButton.styleFrom(minimumSize: const Size(88, 48)),
        child: Text(
          context.l10n.deleteAccount,
          style: Theme.of(
            context,
          ).textTheme.labelLarge?.copyWith(fontSize: 15, color: red),
        ),
      ),
    );
  }
}
