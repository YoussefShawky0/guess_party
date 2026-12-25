import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// A page-sized failure: the shocked crew figure, a short title, the reason
/// as a soft line and one clear way out. Retry is the main button when there
/// is one; otherwise Go Back is.
class ErrorScreen extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;
  final VoidCallback? onGoBack;

  const ErrorScreen({
    super.key,
    required this.message,
    this.onRetry,
    this.onGoBack,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final isTablet = MediaQuery.sizeOf(context).width > 600;
    final retry = onRetry;
    final goBack = onGoBack;

    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isTablet ? 32 : 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Image.asset(
                    'assets/images/crew/box_shock.png',
                    height: isTablet ? 140 : 110,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 16),
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.somethingWentWrong,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: colors.textPrimary,
                        fontSize: isTablet ? 24 : 20,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: softText(
                      context,
                      size: isTablet ? 16 : 14,
                      color: colors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (retry != null)
                    GameButton(label: l10n.retry, onPressed: retry)
                  else if (goBack != null)
                    GameButton(label: l10n.goBack, onPressed: goBack),
                  if (retry != null && goBack != null) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: goBack,
                      style: TextButton.styleFrom(
                        minimumSize: const Size(44, 44),
                        foregroundColor: colors.textSecondary,
                      ),
                      child: Text(l10n.goBack),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
