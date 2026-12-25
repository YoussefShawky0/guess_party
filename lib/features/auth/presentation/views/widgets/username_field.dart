import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/utils/validators.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// "What's your name?": the question, the field with the gold border and a
/// caption saying who sees the name.
class UsernameField extends StatelessWidget {
  const UsernameField({
    required this.controller,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = AppColors.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final gold = dark ? AppColors.rewardGold : AppColors.rewardGoldEdge;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(18),
      borderSide: BorderSide(color: color, width: 2),
    );
    final theme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(2, 0, 2, 9),
          child: Text(
            l10n.authNameHeading,
            style: theme.titleLarge!.copyWith(
              color: colors.textPrimary,
              fontSize: 17,
            ),
          ),
        ),
        Semantics(
          label: l10n.authNameHeading,
          container: true,
          child: TextFormField(
            key: const Key('guest-username-field'),
            controller: controller,
            enabled: enabled,
            scrollPadding: const EdgeInsets.only(bottom: 160),
            style: theme.titleLarge!.copyWith(
              color: colors.textPrimary,
              fontSize: 19,
              height: 1.7,
            ),
            decoration: InputDecoration(
              filled: true,
              fillColor: colors.surface,
              contentPadding: const EdgeInsets.all(15),
              border: border(gold),
              enabledBorder: border(gold),
              disabledBorder: border(gold.withValues(alpha: .5)),
              focusedBorder: border(gold),
              errorBorder: border(AppColors.error),
              focusedErrorBorder: border(AppColors.error),
            ),
            validator: Validators.username,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.words,
            autocorrect: false,
            enableSuggestions: false,
          ),
        ),
        Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(4, 8, 4, 0),
          child: Text(l10n.authNameCaption, style: softText(context)),
        ),
      ],
    );
  }
}
