import 'package:flutter/material.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';
import 'package:guess_party/core/config/app_config.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/services/update_service.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:in_app_update/in_app_update.dart';

Future<void> checkForUpdates({
  required BuildContext context,
  required AppConfig config,
  required String appVersion,
}) async {
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => GameDialog(
      title: context.l10n.checkingForUpdates,
      message: context.l10n.pleaseWait,
      icon: SizedBox(
        width: 24,
        height: 24,
        child: CircularProgressIndicator(
          color: AppColors.primary,
          strokeWidth: 3,
        ),
      ),
      actions: const [],
    ),
  );

  final updateInfo = await UpdateService.checkForUpdate(config);
  if (!context.mounted) return;
  Navigator.of(context).pop();

  if (updateInfo == null) {
    _showUpdateErrorDialog(context);
  } else if (updateInfo.updateAvailability ==
      UpdateAvailability.updateAvailable) {
    _showUpdateAvailableDialog(context, updateInfo, config);
  } else {
    _showUpToDateDialog(context, appVersion);
  }
}

void _showUpToDateDialog(BuildContext context, String appVersion) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => GameDialog(
      icon: Icon(
        Icons.check_circle_rounded,
        color: AppColors.success,
        size: 24,
      ),
      title: context.l10n.upToDate,
      message: context.l10n.latestVersionMessage(appVersion),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.l10n.ok),
        ),
      ],
    ),
  );
}

void _showUpdateAvailableDialog(
  BuildContext context,
  AppUpdateInfo updateInfo,
  AppConfig config,
) {
  final canImmediate = updateInfo.immediateUpdateAllowed;
  final canFlexible = updateInfo.flexibleUpdateAllowed;
  if (!canImmediate && !canFlexible) {
    _showUpdateErrorDialog(context);
    return;
  }

  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (dialogContext) => GameDialog(
      icon: Icon(
        Icons.system_update_rounded,
        color: AppColors.primary,
        size: 24,
      ),
      title: context.l10n.updateAvailable,
      message: context.l10n.playStoreUpdateMessage,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.l10n.later),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(dialogContext).pop();
            if (canImmediate) {
              UpdateService.performImmediateUpdate(config);
            } else {
              UpdateService.startFlexibleUpdate(config);
            }
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text(
            canImmediate ? context.l10n.updateNow : context.l10n.update,
          ),
        ),
      ],
    ),
  );
}

void _showUpdateErrorDialog(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (dialogContext) => GameDialog(
      icon: Icon(
        Icons.warning_amber_rounded,
        color: AppColors.warning,
        size: 24,
      ),
      title: context.l10n.updateCheckFailed,
      message: context.l10n.updateCheckFailedMessage,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(),
          child: Text(context.l10n.ok),
        ),
      ],
    ),
  );
}
