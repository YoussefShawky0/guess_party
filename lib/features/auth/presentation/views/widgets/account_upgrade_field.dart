import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';

/// The one text field style of the "Secure your account" screen: filled,
/// rounded, a leading icon, a 2 px focus border. With [ltr] the text is typed
/// left-to-right even in Arabic (email, password) and sits next to the icon.
class AccountUpgradeField extends StatelessWidget {
  const AccountUpgradeField({
    super.key,
    required this.controller,
    required this.label,
    required this.icon,
    required this.validator,
    this.enabled = true,
    this.ltr = false,
    this.obscureText = false,
    this.keyboardType,
    this.textInputAction,
    this.autofillHints,
    this.onSubmitted,
    this.suffix,
    this.helperText,
    this.autovalidate = false,
    this.textCapitalization = TextCapitalization.none,
  });

  final TextEditingController controller;
  final String label;
  final IconData icon;
  final String? Function(String?) validator;
  final bool enabled;

  /// Email and password: left-to-right, no autocorrect, no suggestions.
  final bool ltr;
  final bool obscureText;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final Iterable<String>? autofillHints;
  final ValueChanged<String>? onSubmitted;
  final Widget? suffix;
  final String? helperText;

  /// Validate while typing (after the first failed submit).
  final bool autovalidate;
  final TextCapitalization textCapitalization;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tokens = GameTokens.of(context);
    final radius = BorderRadius.circular(tokens.radius.md);
    final rtl = Directionality.of(context) == TextDirection.rtl;

    OutlineInputBorder border(Color color, [double width = 1]) =>
        OutlineInputBorder(
          borderRadius: radius,
          borderSide: BorderSide(color: color, width: width),
        );

    return TextFormField(
      controller: controller,
      enabled: enabled,
      obscureText: obscureText,
      autocorrect: !ltr,
      enableSuggestions: !ltr,
      keyboardType: keyboardType,
      textInputAction: textInputAction,
      autofillHints: autofillHints,
      textCapitalization: textCapitalization,
      textDirection: ltr ? TextDirection.ltr : null,
      // Left-to-right text in an Arabic screen starts at the icon side.
      textAlign: ltr
          ? (rtl ? TextAlign.right : TextAlign.left)
          : TextAlign.start,
      inputFormatters: ltr
          ? [FilteringTextInputFormatter.deny(RegExp(r'[\r\n]'))]
          : null,
      cursorColor: AppColors.primaryLight,
      style: TextStyle(color: colors.textPrimary, fontSize: 16),
      validator: validator,
      autovalidateMode: autovalidate
          ? AutovalidateMode.always
          : AutovalidateMode.disabled,
      onFieldSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: colors.textSecondary),
        floatingLabelStyle: TextStyle(color: colors.textSecondary),
        helperText: helperText,
        helperMaxLines: 2,
        helperStyle: TextStyle(color: colors.textSecondary),
        errorMaxLines: 3,
        errorStyle: const TextStyle(color: AppColors.error),
        prefixIcon: Icon(icon, color: colors.textMuted),
        suffixIcon: suffix,
        filled: true,
        // An inset well: inputFill is the colour of a button in dark theme.
        fillColor: colors.background,
        contentPadding: EdgeInsetsDirectional.symmetric(
          horizontal: tokens.spacing.lg,
          vertical: tokens.spacing.lg,
        ),
        border: border(colors.cardBorder),
        enabledBorder: border(colors.cardBorder),
        disabledBorder: border(colors.cardBorder.withValues(alpha: 0.5)),
        focusedBorder: border(AppColors.primaryLight, 2),
        errorBorder: border(AppColors.error, 2),
        focusedErrorBorder: border(AppColors.error, 2),
      ),
    );
  }
}
