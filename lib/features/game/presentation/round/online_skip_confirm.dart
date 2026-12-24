import 'package:flutter/material.dart';
import 'package:guess_party/l10n/l10n.dart';

/// The host's "are you sure?" before ending a phase early. True when they
/// confirmed. Callers check `context.mounted` before acting on the answer.
Future<bool> confirmOnlineSkip(
  BuildContext context, {
  required String title,
  required String message,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: Text(dialogContext.l10n.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: Text(dialogContext.l10n.skip),
        ),
      ],
    ),
  );
  return confirmed == true;
}
