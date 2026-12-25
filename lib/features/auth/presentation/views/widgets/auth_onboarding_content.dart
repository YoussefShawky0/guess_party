import 'package:flutter/material.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

import 'auth_stage.dart';
import 'auth_text_action.dart';
import 'session_ended_banner.dart';
import 'username_field.dart';

/// The sign-in screen as drawn: blue stage, the name, and at the bottom the
/// main button and "I have an account". Scrolls when the keyboard or a large
/// text size leaves too little room.
class AuthOnboardingContent extends StatelessWidget {
  const AuthOnboardingContent({
    required this.formKey,
    required this.usernameController,
    required this.isLoading,
    required this.sessionEnded,
    required this.onStartPlaying,
    required this.onLogin,
    super.key,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController usernameController;
  final bool isLoading;
  final bool sessionEnded;
  final VoidCallback onStartPlaying;
  final VoidCallback onLogin;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          // Spread out: the footer sits at the bottom edge when there is room
          // and scrolls with the rest when there is not.
          child: Form(
            key: formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  children: [
                    const AuthStage(),
                    _Column(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        18,
                        24,
                        18,
                        0,
                      ),
                      children: [
                        if (sessionEnded) ...[
                          const SessionEndedBanner(),
                          const SizedBox(height: 16),
                        ],
                        UsernameField(
                          controller: usernameController,
                          enabled: !isLoading,
                        ),
                      ],
                    ),
                  ],
                ),
                _Column(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    18,
                    12,
                    18,
                    20 + bottom,
                  ),
                  children: [
                    GameButton(
                      key: const Key('guest-start-button'),
                      label: l10n.authPlay,
                      isLoading: isLoading,
                      onPressed: isLoading ? null : onStartPlaying,
                    ),
                    const SizedBox(height: 4),
                    AuthTextAction(
                      key: const Key('auth-login-action'),
                      label: l10n.authHaveAccount,
                      onPressed: isLoading ? null : onLogin,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A column at most 600 px wide, centred.
class _Column extends StatelessWidget {
  const _Column({required this.padding, required this.children});

  final EdgeInsetsGeometry padding;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 600),
      child: Padding(
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    ),
  );
}
