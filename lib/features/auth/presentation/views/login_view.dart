import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_state.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/auth_text_action.dart';
import 'widgets/login_fields.dart';
import 'widgets/password_reset_dialog.dart';

/// Email sign-in, sign-up and the legacy username sign-in, one page with
/// three modes. Opens from "I have an account".
class LoginView extends StatefulWidget {
  const LoginView({super.key});

  @override
  State<LoginView> createState() => _LoginViewState();
}

class _LoginViewState extends State<LoginView> {
  final _identifierController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  LoginMode _mode = LoginMode.signIn;

  @override
  void dispose() {
    _identifierController.dispose();
    _displayNameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _setMode(LoginMode mode) {
    setState(() {
      _mode = mode;
      _formKey.currentState?.reset();
    });
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final cubit = context.read<AuthCubit>();
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text;
    switch (_mode) {
      case LoginMode.signIn:
        cubit.signInWithPassword(identifier, password);
      case LoginMode.signUp:
        cubit.signUp(identifier, _displayNameController.text.trim(), password);
      case LoginMode.legacy:
        cubit.signInLegacyWithPassword(identifier, password);
    }
  }

  Future<void> _resetPassword() async {
    final email = await showPasswordResetDialog(context);
    if (!mounted || email == null) return;
    context.read<AuthCubit>().requestPasswordReset(email);
  }

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(AppRoutes.auth);
    }
  }

  void _onState(BuildContext context, AuthState state) {
    if (state is AuthSuccess) {
      context.go(AppRoutes.home);
    } else if (state is AuthError) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.code),
      );
    } else if (state is AuthMessage) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(localizedErrorMessage(context.l10n, state.code)),
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isSignUp = _mode == LoginMode.signUp;
    final isLegacy = _mode == LoginMode.legacy;
    final title = isSignUp
        ? l10n.createAccount
        : isLegacy
        ? l10n.legacyAccount
        : l10n.welcomeBack;

    return Scaffold(
      body: SafeArea(
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: _onState,
          builder: (context, state) {
            final loading = state is AuthLoading;
            return Column(
              children: [
                PageHeader(
                  key: const Key('login-header-title'),
                  title: title,
                  onBack: _back,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      18,
                      12,
                      18,
                      24,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (isLegacy) ...[
                                Text(
                                  l10n.legacyAccountHelp,
                                  textAlign: TextAlign.center,
                                  style: softText(context, size: 13),
                                ),
                                const SizedBox(height: 16),
                              ],
                              LoginFields(
                                mode: _mode,
                                enabled: !loading,
                                nameController: _displayNameController,
                                identifierController: _identifierController,
                                passwordController: _passwordController,
                                onSubmitted: _submit,
                              ),
                              if (_mode == LoginMode.signIn)
                                AuthTextAction(
                                  label: l10n.forgotPassword,
                                  onPressed: loading ? null : _resetPassword,
                                ),
                              const SizedBox(height: 16),
                              GameButton(
                                label: isSignUp
                                    ? l10n.createAccount
                                    : isLegacy
                                    ? l10n.legacyLogin
                                    : l10n.login,
                                isLoading: loading,
                                onPressed: _submit,
                              ),
                              const SizedBox(height: 8),
                              AuthTextAction(
                                label: isSignUp
                                    ? l10n.alreadyHaveAccount
                                    : l10n.createVerifiedAccount,
                                onPressed: loading
                                    ? null
                                    : () => _setMode(
                                        isSignUp
                                            ? LoginMode.signIn
                                            : LoginMode.signUp,
                                      ),
                              ),
                              AuthTextAction(
                                label: isLegacy
                                    ? l10n.backToEmailLogin
                                    : l10n.useLegacyAccount,
                                onPressed: loading
                                    ? null
                                    : () => _setMode(
                                        isLegacy
                                            ? LoginMode.signIn
                                            : LoginMode.legacy,
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
