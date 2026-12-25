import 'package:flutter/material.dart';
import 'package:guess_party/core/utils/validators.dart';
import 'package:guess_party/l10n/l10n.dart';

/// Asks for the account email. Returns it once it is valid, null when
/// cancelled.
Future<String?> showPasswordResetDialog(BuildContext context) =>
    showDialog<String>(
      context: context,
      builder: (_) => const _PasswordResetDialog(),
    );

class _PasswordResetDialog extends StatefulWidget {
  const _PasswordResetDialog();

  @override
  State<_PasswordResetDialog> createState() => _PasswordResetDialogState();
}

class _PasswordResetDialogState extends State<_PasswordResetDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final value = _controller.text.trim();
    if (Validators.email(value) == null) Navigator.of(context).pop(value);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      title: Text(l10n.resetPassword),
      content: TextField(
        controller: _controller,
        keyboardType: TextInputType.emailAddress,
        autofillHints: const [AutofillHints.email],
        decoration: InputDecoration(labelText: l10n.email),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(onPressed: _send, child: Text(l10n.sendLink)),
      ],
    );
  }
}
