import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/router/app_routes.dart';
import 'package:guess_party/core/services/auth_session_service.dart';
import 'package:guess_party/core/utils/validators.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:guess_party/features/auth/presentation/cubit/auth_state.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/page_header.dart';
import 'package:guess_party/shared/design/soft_text.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

import 'widgets/account_upgrade_field.dart';
import 'widgets/account_upgrade_parts.dart';

/// Opened from the reset link in the email: choose a new password. An expired
/// or missing recovery session shows a way back to sign-in instead.
class ResetPasswordView extends StatefulWidget {
  const ResetPasswordView({required this.session, super.key});

  final AuthSessionService session;

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _passwordController = TextEditingController();
  final _confirmationController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmationController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      context.read<AuthCubit>().updateRecoveredPassword(
        _passwordController.text,
      );
    }
  }

  void _toLogin() => context.go(AppRoutes.login);

  void _back() => context.canPop() ? context.pop() : _toLogin();

  void _onState(BuildContext context, AuthState state) {
    if (state is AuthError) {
      ErrorSnackBar.show(
        context,
        localizedErrorMessage(context.l10n, state.code),
      );
    } else if (state is AuthPasswordUpdated) {
      _toLogin();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageHeader(title: l10n.chooseNewPassword, onBack: _back),
            Expanded(
              child: CustomScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 600),
                        child: Padding(
                          padding: const EdgeInsetsDirectional.fromSTEB(
                            18,
                            12,
                            18,
                            20,
                          ),
                          child: widget.session.hasPasswordRecoverySession
                              ? BlocConsumer<AuthCubit, AuthState>(
                                  listener: _onState,
                                  builder: (context, state) =>
                                      _form(state is AuthLoading),
                                )
                              : _expired(),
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

  Widget _form(bool loading) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CrewFigure('assets/images/crew/pear_calm.png'),
        const SizedBox(height: 8),
        Text(
          l10n.enterNewPassword,
          textAlign: TextAlign.center,
          style: softText(context, size: 14),
        ),
        const SizedBox(height: 16),
        AccountUpgradeCard(
          child: AutofillGroup(
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  AccountUpgradeField(
                    controller: _passwordController,
                    label: l10n.newPassword,
                    icon: Icons.lock_outline,
                    enabled: !loading,
                    gameFont: true,
                    ltr: true,
                    obscureText: true,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: Validators.password,
                  ),
                  const SizedBox(height: 12),
                  AccountUpgradeField(
                    controller: _confirmationController,
                    label: l10n.confirmPassword,
                    icon: Icons.lock_outline,
                    enabled: !loading,
                    gameFont: true,
                    ltr: true,
                    obscureText: true,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    onSubmitted: (_) => _submit(),
                    validator: (value) => value != _passwordController.text
                        ? l10n.passwordsDoNotMatch
                        : null,
                  ),
                ],
              ),
            ),
          ),
        ),
        const Spacer(),
        const SizedBox(height: 16),
        GameButton(
          label: l10n.updatePassword,
          isLoading: loading,
          onPressed: _submit,
        ),
      ],
    );
  }

  Widget _expired() {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _CrewFigure('assets/images/crew/box_shock.png'),
        const SizedBox(height: 8),
        Text(
          l10n.recoveryLinkExpired,
          textAlign: TextAlign.center,
          style: softText(context, size: 14),
        ),
        const Spacer(),
        const SizedBox(height: 16),
        GameButton(label: l10n.returnToLogin, onPressed: _toLogin),
      ],
    );
  }
}

/// A small crew figure above the text. Decoration: screen readers skip it.
class _CrewFigure extends StatelessWidget {
  const _CrewFigure(this.asset);

  final String asset;

  @override
  Widget build(BuildContext context) =>
      Image.asset(asset, height: 110, excludeFromSemantics: true);
}
