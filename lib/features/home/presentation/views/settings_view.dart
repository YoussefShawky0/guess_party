import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/localization/locale_cubit.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/ad_consent_service.dart';
import 'package:guess_party/core/services/analytics_service.dart'
    show StoreSource;
import 'package:guess_party/core/services/store_service.dart';
import 'package:guess_party/core/services/update_service.dart';
import 'package:guess_party/core/theme/theme_cubit.dart';
import 'package:guess_party/features/home/domain/repositories/home_repository.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/account_deletion_dialog.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/feedback_settings_section.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/how_to_play_dialog.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_picker_sheets.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_section.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/settings_tile.dart';
import 'package:guess_party/features/home/presentation/views/widgets/settings/update_dialogs.dart';
import 'package:guess_party/l10n/l10n.dart';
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
    super.key,
  });

  final ThemeCubit themeCubit;
  final LocaleCubit localeCubit;
  final AppConfig config;
  final HomeRepository homeRepository;

  /// The Store tile shows unless the store is unavailable and nothing is owned.
  final StoreService storeService;

  /// The Ad privacy choices tile shows only when Google says it is required.
  final AdConsentService adConsent;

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

  String _appVersion = '...';
  bool _privacyOptionsRequired = false;

  @override
  void initState() {
    super.initState();
    _loadAppVersion();
    unawaited(_loadPrivacyOptions());
  }

  Future<void> _loadPrivacyOptions() async {
    try {
      final required = await widget.adConsent.privacyOptionsRequired();
      if (mounted && required) setState(() => _privacyOptionsRequired = true);
    } catch (_) {
      // No tile when Google cannot say.
    }
  }

  Future<void> _loadAppVersion() async {
    final info = await PackageInfo.fromPlatform();
    if (mounted) setState(() => _appVersion = info.version);
  }

  @override
  Widget build(BuildContext context) {
    final isTablet = MediaQuery.sizeOf(context).width > 600;
    final spacing = SizedBox(height: isTablet ? 24 : 16);

    return Scaffold(
      backgroundColor: AppColors.of(context).background,
      appBar: AppBar(
        title: Text(context.l10n.settings),
        backgroundColor: AppColors.of(context).surface,
        foregroundColor: AppColors.of(context).textPrimary,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.pop(),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.all(isTablet ? 24 : 16),
        children: [
          _buildHowToPlaySection(context, isTablet),
          spacing,
          _buildAppearanceSection(isTablet),
          spacing,
          _buildLanguageSection(isTablet),
          spacing,
          FeedbackSettingsSection(isTablet: isTablet),
          spacing,
          _buildStoreSection(isTablet),
          _buildAccountSection(context, isTablet),
          spacing,
          _buildAboutSection(context, isTablet),
        ],
      ),
    );
  }

  Widget _buildHowToPlaySection(BuildContext context, bool isTablet) {
    return SettingsSection(
      icon: FontAwesomeIcons.circleQuestion,
      title: context.l10n.howToPlay,
      isTablet: isTablet,
      children: [
        SettingsTile(
          icon: FontAwesomeIcons.gamepad,
          title: context.l10n.gameRules,
          subtitle: context.l10n.learnHowToPlay,
          isTablet: isTablet,
          onTap: () => showHowToPlayDialog(context: context),
        ),
      ],
    );
  }

  Widget _buildAppearanceSection(bool isTablet) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      bloc: widget.themeCubit,
      builder: (context, themeMode) {
        final themeName = switch (themeMode) {
          ThemeMode.dark => context.l10n.dark,
          ThemeMode.light => context.l10n.light,
          ThemeMode.system => context.l10n.systemDefault,
        };
        return SettingsSection(
          icon: FontAwesomeIcons.paintbrush,
          title: context.l10n.appearance,
          isTablet: isTablet,
          children: [
            SettingsTile(
              icon: FontAwesomeIcons.palette,
              title: context.l10n.theme,
              subtitle: themeName,
              isTablet: isTablet,
              onTap: () => showThemePicker(
                context: context,
                current: themeMode,
                themeCubit: widget.themeCubit,
                isTablet: isTablet,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildLanguageSection(bool isTablet) {
    return BlocBuilder<LocaleCubit, Locale?>(
      bloc: widget.localeCubit,
      builder: (context, locale) {
        final languageName = switch (locale?.languageCode) {
          'en' => context.l10n.english,
          'ar' => context.l10n.arabic,
          _ => context.l10n.systemDefaultLanguage,
        };
        return SettingsSection(
          icon: FontAwesomeIcons.language,
          title: context.l10n.language,
          isTablet: isTablet,
          children: [
            SettingsTile(
              key: const Key('settings-language'),
              icon: FontAwesomeIcons.language,
              title: context.l10n.language,
              subtitle: languageName,
              isTablet: isTablet,
              onTap: () => showLanguagePicker(
                context: context,
                current: locale,
                localeCubit: widget.localeCubit,
                isTablet: isTablet,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildStoreSection(bool isTablet) {
    return StreamBuilder<StoreSnapshot>(
      stream: widget.storeService.changes,
      initialData: widget.storeService.current,
      builder: (context, snapshot) {
        final store = snapshot.data ?? widget.storeService.current;
        final showStore =
            store.availability != StoreAvailability.unavailable ||
            store.owned.isNotEmpty;
        if (!showStore) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: isTablet ? 24 : 16),
          child: SettingsSection(
            icon: FontAwesomeIcons.store,
            title: context.l10n.storeTitle,
            isTablet: isTablet,
            children: [
              if (showStore)
                SettingsTile(
                  key: const Key('settings-store'),
                  icon: FontAwesomeIcons.bagShopping,
                  title: context.l10n.storeTitle,
                  subtitle: context.l10n.storeTileSubtitle,
                  isTablet: isTablet,
                  onTap: () => context.push(
                    AppRoutes.store,
                    extra: StoreSource.settings,
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAccountSection(BuildContext context, bool isTablet) {
    return SettingsSection(
      icon: FontAwesomeIcons.userShield,
      title: context.l10n.account,
      isTablet: isTablet,
      children: [
        SettingsTile(
          key: const Key('settings-delete-account'),
          icon: FontAwesomeIcons.trashCan,
          title: context.l10n.deleteAccount,
          subtitle: context.l10n.deleteAccountSubtitle,
          isTablet: isTablet,
          onTap: () => confirmAccountDeletion(
            context: context,
            deleteAccount: widget.homeRepository.deleteAccount,
          ),
        ),
      ],
    );
  }

  Widget _buildAboutSection(BuildContext context, bool isTablet) {
    final config = widget.config;
    return SettingsSection(
      icon: FontAwesomeIcons.circleInfo,
      title: context.l10n.about,
      isTablet: isTablet,
      children: [
        SettingsTile(
          icon: FontAwesomeIcons.mobileScreen,
          title: context.l10n.appVersion,
          subtitle: _appVersion,
          isTablet: isTablet,
        ),
        SettingsTile(
          icon: FontAwesomeIcons.code,
          title: context.l10n.developer,
          subtitle: 'Youssef Shawky',
          isTablet: isTablet,
          onTap: () =>
              launchUrl(_developerUri, mode: LaunchMode.externalApplication),
        ),
        if (UpdateService.isSupported(config))
          SettingsTile(
            icon: FontAwesomeIcons.download,
            title: context.l10n.checkForUpdates,
            subtitle: context.l10n.managedByGooglePlay,
            isTablet: isTablet,
            onTap: () => checkForUpdates(
              context: context,
              config: config,
              appVersion: _appVersion,
            ),
          ),
        if (_privacyOptionsRequired)
          SettingsTile(
            key: const Key('settings-ad-privacy'),
            icon: FontAwesomeIcons.userLock,
            title: context.l10n.adPrivacyChoices,
            subtitle: context.l10n.adPrivacyChoicesSubtitle,
            isTablet: isTablet,
            onTap: () => unawaited(widget.adConsent.showPrivacyOptions()),
          ),
        SettingsTile(
          icon: FontAwesomeIcons.fileShield,
          title: context.l10n.privacyPolicy,
          subtitle: context.l10n.viewPrivacyPolicy,
          isTablet: isTablet,
          onTap: () => launchUrl(
            _privacyPolicyUri,
            mode: LaunchMode.externalApplication,
          ),
        ),
      ],
    );
  }
}
