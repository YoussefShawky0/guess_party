import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_state.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_field.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_hero.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_parts.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_steps.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_validators.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// Which part of the screen is shown. Local state, set by the cubit listener;
/// loading and errors never change it.
enum _Step { form, password, done }

/// "Secure your account": two short steps (email, then password) and a done
/// screen. Needs an [AuthCubit] above it.
class AccountUpgradeView extends StatefulWidget {
  const AccountUpgradeView({
    required this.session,
    this.loadAvatarId,
    super.key,
  });

  final AuthSessionService session;

  /// The player's chosen avatar id, loaded once for the hero. Null result or
  /// a failure keeps the default avatar.
  final Future<String?> Function()? loadAvatarId;

  @override
  State<AccountUpgradeView> createState() => _AccountUpgradeViewState();
}

class _AccountUpgradeViewState extends State<AccountUpgradeView> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  late _Step _step;
  String? _avatarId;

  /// The address the link was sent to (trimmed, as sent).
  String? _usedEmail;
  bool _obscure = true;
  bool _emailSubmitFailed = false;
  bool _passwordSubmitFailed = false;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    _nameController.text = session.currentUsername;
    _step = session.isAnonymous || session.isLegacyAccount
        ? _Step.form
        : session.needsPassword
        ? _Step.password
        : _Step.done;
    unawaited(_loadAvatar());
  }

  Future<void> _loadAvatar() async {
    try {
      final id = await widget.loadAvatarId?.call();
      if (!mounted) return;
      setState(() => _avatarId = id);
    } catch (_) {
      // The default avatar stays.
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  AuthCubit get _cubit => context.read<AuthCubit>();

  bool get _busy => _cubit.state is AuthLoading;

  void _sendLink() {
    if (_busy) return;
    if (!_emailFormKey.currentState!.validate()) {
      setState(() => _emailSubmitFailed = true);
      return;
    }
    _cubit.beginAccountUpgrade(
      _emailController.text.trim(),
      _nameController.text.trim(),
    );
  }

  void _finish() {
    if (_busy) return;
    if (!_passwordFormKey.currentState!.validate()) {
      setState(() => _passwordSubmitFailed = true);
      return;
    }
    _cubit.setVerifiedAccountPassword(_passwordController.text);
  }

  void _changeEmail() {
    if (_busy) return;
    // The link was opened meanwhile: the server refuses another email change.
    setState(
      () => _step = widget.session.needsPassword ? _Step.password : _Step.form,
    );
  }

  void _leave() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.home);
    }
  }

  void _onState(BuildContext context, AuthState state) {
    if (state is AuthError) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.code),
      );
    } else if (state is AuthUpgradePending) {
      setState(() {
        _usedEmail = _emailController.text.trim();
        _step = _Step.password;
      });
    } else if (state is AuthMessage) {
      if (state.code == AppErrorCode.accountUpgradeComplete) {
        setState(() => _step = _Step.done);
      } else {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              content: Text(localizedErrorMessage(context.l10n, state.code)),
            ),
          );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        title: Text(context.l10n.secureYourAccount),
        backgroundColor: colors.background,
        foregroundColor: colors.textPrimary,
        elevation: 0,
      ),
      body: AnimatedGameBackground(
        child: SafeArea(
          child: SingleChildScrollView(
            key: const Key('account-upgrade-scroll'),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 520),
                child: BlocConsumer<AuthCubit, AuthState>(
                  listener: _onState,
                  builder: (context, state) =>
                      _content(context, loading: state is AuthLoading),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _content(BuildContext context, {required bool loading}) {
    final tokens = GameTokens.of(context);
    final session = widget.session;
    final secured = _step == _Step.done;
    final username = session.currentUsername;
    final gap = SizedBox(height: tokens.spacing.md);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Padding(
            padding: EdgeInsetsDirectional.only(end: tokens.spacing.sm),
            child: AccountUpgradeHero(
              name: username,
              avatarId: AvatarCatalog.resolve(
                _avatarId,
                seed: session.currentUserId ?? username,
              ),
              secured: secured,
            ),
          ),
        ),
        gap,
        switch (_step) {
          _Step.form => _formStep(context, loading: loading),
          _Step.password => _passwordStep(context, loading: loading),
          _Step.done => _doneStep(context),
        },
      ],
    );
  }

  Widget _title(BuildContext context, String text) => Semantics(
    header: true,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
        color: AppColors.of(context).textPrimary,
      ),
    ),
  );

  Widget _body(BuildContext context, String text) => Text(
    text,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: AppColors.of(context).textSecondary,
      fontSize: 15,
      height: 1.35,
    ),
  );

  Widget _formStep(BuildContext context, {required bool loading}) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, l10n.secureHeroTitle),
        SizedBox(height: tokens.spacing.xs),
        _body(context, l10n.secureHeroBody),
        SizedBox(height: tokens.spacing.md),
        const AccountUpgradeBenefits(),
        SizedBox(height: tokens.spacing.md),
        AccountUpgradeCard(
          child: AutofillGroup(
            child: Form(
              key: _emailFormKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const AccountUpgradeStepIndicator(step: 1),
                  SizedBox(height: tokens.spacing.lg),
                  AccountUpgradeField(
                    key: const Key('account-upgrade-name'),
                    controller: _nameController,
                    label: l10n.secureNameLabel,
                    icon: Icons.person_outline,
                    enabled: !loading,
                    autovalidate: _emailSubmitFailed,
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.nickname],
                    validator: AccountUpgradeValidators.name(l10n),
                  ),
                  SizedBox(height: tokens.spacing.md),
                  AccountUpgradeField(
                    key: const Key('account-upgrade-email'),
                    controller: _emailController,
                    label: l10n.secureEmailLabel,
                    icon: Icons.mail_outline,
                    enabled: !loading,
                    ltr: true,
                    autovalidate: _emailSubmitFailed,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    onSubmitted: (_) => _sendLink(),
                    validator: AccountUpgradeValidators.email(l10n),
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: tokens.spacing.md),
        GameButton(
          key: const Key('account-upgrade-send'),
          label: l10n.secureSendLink,
          isLoading: loading,
          onPressed: _sendLink,
        ),
      ],
    );
  }

  Widget _passwordStep(BuildContext context, {required bool loading}) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final colors = AppColors.of(context);
    // Email already confirmed: only the password is missing.
    final verified = widget.session.needsPassword;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AccountUpgradeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const AccountUpgradeStepIndicator(step: 2),
              SizedBox(height: tokens.spacing.lg),
              _title(
                context,
                verified
                    ? l10n.secureChoosePasswordTitle
                    : l10n.secureCheckInboxTitle,
              ),
              SizedBox(height: tokens.spacing.xs),
              _body(
                context,
                verified
                    ? l10n.secureChoosePasswordBody
                    : l10n.secureCheckInboxBody,
              ),
              SizedBox(height: tokens.spacing.sm),
              AccountUpgradeEmailPill(
                email: _usedEmail ?? widget.session.currentEmail ?? '',
              ),
              if (!verified) ...[
                SizedBox(height: tokens.spacing.sm),
                _body(context, l10n.secureCheckInboxNext),
              ],
              SizedBox(height: tokens.spacing.lg),
              AutofillGroup(
                child: Form(
                  key: _passwordFormKey,
                  child: AccountUpgradeField(
                    key: const Key('account-upgrade-password'),
                    controller: _passwordController,
                    label: l10n.securePasswordLabel,
                    icon: Icons.lock_outline,
                    enabled: !loading,
                    ltr: true,
                    obscureText: _obscure,
                    autovalidate: _passwordSubmitFailed,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    helperText: l10n.securePasswordHint,
                    onSubmitted: (_) => _finish(),
                    validator: AccountUpgradeValidators.password(l10n),
                    suffix: IconButton(
                      key: const Key('account-upgrade-toggle-password'),
                      constraints: const BoxConstraints(
                        minWidth: 48,
                        minHeight: 48,
                      ),
                      tooltip: _obscure
                          ? l10n.secureShowPassword
                          : l10n.secureHidePassword,
                      icon: Icon(
                        _obscure ? Icons.visibility : Icons.visibility_off,
                        color: colors.textMuted,
                      ),
                      onPressed: loading
                          ? null
                          : () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: tokens.spacing.md),
        GameButton(
          key: const Key('account-upgrade-finish'),
          label: l10n.secureFinish,
          isLoading: loading,
          onPressed: _finish,
        ),
        if (!verified) ...[
          SizedBox(height: tokens.spacing.xs),
          Center(
            child: TextButton(
              key: const Key('account-upgrade-change-email'),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: colors.textSecondary,
                textStyle: Theme.of(
                  context,
                ).textTheme.labelLarge?.copyWith(fontSize: 16),
              ),
              onPressed: loading ? null : _changeEmail,
              child: Text(l10n.secureChangeEmail, textAlign: TextAlign.center),
            ),
          ),
        ],
      ],
    );
  }

  Widget _doneStep(BuildContext context) {
    final l10n = context.l10n;
    final tokens = GameTokens.of(context);
    final email = (_usedEmail ?? widget.session.currentEmail ?? '').trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title(context, l10n.secureDoneTitle),
        if (email.isNotEmpty) ...[
          SizedBox(height: tokens.spacing.xs),
          _body(context, l10n.secureDoneBody),
          SizedBox(height: tokens.spacing.md),
          AccountUpgradeEmailPill(email: email),
        ],
        SizedBox(height: tokens.spacing.xl),
        GameButton(
          key: const Key('account-upgrade-done'),
          label: l10n.secureDoneButton,
          onPressed: _leave,
        ),
      ],
    );
  }
}
