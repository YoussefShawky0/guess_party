import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/widgets/error_snackbar.dart';

/// `ABCD2345` -> `ABCD-2345`. Anything that is not 8 characters is left alone.
String formatFriendCode(String code) =>
    code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;

Future<void> copyFriendCode(BuildContext context, String code) async {
  final message = context.l10n.friendCodeCopied;
  await Clipboard.setData(ClipboardData(text: formatFriendCode(code)));
  if (!context.mounted) return;
  ErrorSnackBar.showSuccess(context, message);
}
