import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/error/app_error_localizer.dart';
import 'package:guess_party/core/error/failures.dart';
import 'package:guess_party/l10n/l10n.dart';

typedef DeleteAccountAction = Future<Either<Failure, void>> Function();

Future<void> confirmAccountDeletion({
  required BuildContext context,
  required DeleteAccountAction deleteAccount,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => GameDialog(
      title: context.l10n.deleteAccountTitle,
      message: context.l10n.deleteAccountMessage,
      messageSize: 14,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(context.l10n.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          style: FilledButton.styleFrom(backgroundColor: AppColors.error),
          child: Text(context.l10n.deleteAccount),
        ),
      ],
    ),
  );

  if (confirmed != true || !context.mounted) return;

  // Own the route: Back must not close it, and only it is removed afterwards,
  // whichever navigator Settings sits in and whatever happened meanwhile.
  final navigator = Navigator.of(context, rootNavigator: true);
  final progress = DialogRoute<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => const PopScope(
      canPop: false,
      child: Center(child: CircularProgressIndicator()),
    ),
  );
  unawaited(navigator.push(progress));

  final result = await deleteAccount();
  if (progress.isActive && navigator.mounted) navigator.removeRoute(progress);
  if (!context.mounted) return;

  result.fold(
    (failure) => _showDeleteError(
      context,
      localizedErrorMessage(context.l10n, failure.code),
    ),
    (_) {},
  );
}

void _showDeleteError(BuildContext context, String message) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => GameDialog(
      title: context.l10n.deleteAccountFailed,
      message: context.l10n.errorWithMessage(message),
      messageSize: 14,
    ),
  );
}
