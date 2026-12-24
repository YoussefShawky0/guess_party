import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/core/error/app_error_code.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/l10n/l10n.dart';

class ArenaSectionStatus extends StatelessWidget {
  const ArenaSectionStatus({
    super.key,
    this.title,
    required this.error,
    required this.errorKey,
    required this.loadingKey,
    required this.onRetry,
  });

  final String? title;
  final AppErrorCode? error;
  final Key errorKey;
  final Key loadingKey;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final theme = Theme.of(context).textTheme;
    final label = title;
    final code = error;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (label != null)
          Semantics(
            header: true,
            child: Text(
              label,
              style: theme.titleLarge!.copyWith(color: colors.textPrimary),
            ),
          ),
        if (code == null)
          Center(
            child: Padding(
              padding: EdgeInsets.all(tokens.spacing.lg),
              child: CircularProgressIndicator(
                key: loadingKey,
                semanticsLabel: label ?? context.l10n.cupsTitle,
              ),
            ),
          )
        else
          Row(
            key: errorKey,
            children: [
              Expanded(
                child: Text(
                  localizedErrorMessage(context.l10n, code),
                  style: theme.labelLarge!.copyWith(
                    color: colors.textPrimary,
                    fontSize: 14,
                  ),
                ),
              ),
              SizedBox(width: tokens.spacing.sm),
              Flexible(
                child: TextButton(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(44, 44),
                    textStyle: theme.labelLarge!.copyWith(fontSize: 14),
                  ),
                  onPressed: onRetry,
                  child: Text(context.l10n.retry),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
