import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/game_dialog.dart';

/// Asks what to do with a message: `'mute'` (others only) or `'report'`.
/// Null when the sheet is dismissed.
Future<String?> showChatMessageActions(
  BuildContext context, {
  required bool isCurrentUser,
}) {
  return showModalBottomSheet<String>(
    context: context,
    builder: (sheetContext) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isCurrentUser)
            ListTile(
              leading: const Icon(Icons.volume_off),
              title: Text(context.l10n.mutePlayer),
              onTap: () => Navigator.of(sheetContext).pop('mute'),
            ),
          ListTile(
            leading: const Icon(Icons.flag_outlined),
            title: Text(context.l10n.reportMessage),
            onTap: () => Navigator.of(sheetContext).pop('report'),
          ),
        ],
      ),
    ),
  );
}

/// Asks for the reason of a report. Null when the dialog is cancelled.
Future<String?> askChatReportReason(BuildContext context) => showDialog<String>(
  context: context,
  builder: (_) => const _ReportReasonDialog(),
);

/// Owns its controller, so it lives until the closing animation ends.
class _ReportReasonDialog extends StatefulWidget {
  const _ReportReasonDialog();

  @override
  State<_ReportReasonDialog> createState() => _ReportReasonDialogState();
}

class _ReportReasonDialogState extends State<_ReportReasonDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return GameDialog(
      title: l10n.reportMessage,
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.of(context).textMuted,
          ),
          child: Text(l10n.cancel),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(_reason.text),
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.primary),
          child: Text(l10n.submit),
        ),
      ],
      child: TextField(
        controller: _reason,
        autofocus: true,
        maxLength: 500,
        minLines: 2,
        maxLines: 4,
        decoration: InputDecoration(hintText: l10n.reportReasonHint),
      ),
    );
  }
}
