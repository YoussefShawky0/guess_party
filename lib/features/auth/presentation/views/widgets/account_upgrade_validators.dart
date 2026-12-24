import 'package:guess_party/core/utils/validators.dart';
import 'package:guess_party/l10n/app_localizations.dart';

/// Field validators of the "Secure your account" screen.
///
/// [Validators] decides whether a value is acceptable (and returns English
/// text); here only the decision is used and the message comes from l10n, so
/// the errors are in the app language. Messages say what to do: empty, wrong
/// length, or otherwise not usable.
abstract final class AccountUpgradeValidators {
  static String? Function(String?) name(AppLocalizations l10n) => (value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return l10n.secureErrorNameEmpty;
    if (Validators.username(value) == null) return null;
    if (text.length < 2 || text.length > 20) return l10n.secureErrorNameLength;
    return l10n.secureErrorNameInvalid;
  };

  static String? Function(String?) email(AppLocalizations l10n) => (value) {
    if ((value?.trim() ?? '').isEmpty) return l10n.secureErrorEmailEmpty;
    if (Validators.email(value) == null) return null;
    return l10n.secureErrorEmailInvalid;
  };

  static String? Function(String?) password(AppLocalizations l10n) => (value) {
    if (value == null || value.isEmpty) return l10n.secureErrorPasswordEmpty;
    if (Validators.password(value) == null) return null;
    return l10n.secureErrorPasswordLength;
  };
}
