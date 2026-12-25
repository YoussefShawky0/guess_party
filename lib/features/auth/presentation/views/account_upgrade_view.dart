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
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_done_step.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_form_step.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_hero.dart';
import 'package:guess_party/features/auth/presentation/views/widgets/account_upgrade_password_step.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/animated_game_background.dart';
import 'package:guess_party/shared/design/avatar_catalog.dart';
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
    final username = session.currentUsername;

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
              secured: _step == _Step.done,
            ),
          ),
        ),
        SizedBox(height: tokens.spacing.md),
        switch (_step) {
          _Step.form => AccountUpgradeFormStep(
            formKey: _emailFormKey,
            nameController: _nameController,
            emailController: _emailController,
            loading: loading,
            autovalidate: _emailSubmitFailed,
            onSend: _sendLink,
          ),
          _Step.password => AccountUpgradePasswordStep(
            formKey: _passwordFormKey,
            passwordController: _passwordController,
            email: _usedEmail ?? session.currentEmail ?? '',
            // Email already confirmed: only the password is missing.
            verified: session.needsPassword,
            loading: loading,
            obscure: _obscure,
            autovalidate: _passwordSubmitFailed,
            onToggleObscure: () => setState(() => _obscure = !_obscure),
            onFinish: _finish,
            onChangeEmail: _changeEmail,
          ),
          _Step.done => AccountUpgradeDoneStep(
            email: (_usedEmail ?? session.currentEmail ?? '').trim(),
            onDone: _leave,
          ),
        },
      ],
    );
  }
}
