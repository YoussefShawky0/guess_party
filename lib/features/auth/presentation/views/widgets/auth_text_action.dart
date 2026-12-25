import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';

/// A quiet text button under the main button: game font, at least 48 high.
class AuthTextAction extends StatelessWidget {
  const AuthTextAction({
    super.key,
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: onPressed,
    style: TextButton.styleFrom(
      minimumSize: const Size.fromHeight(48),
      foregroundColor: AppColors.of(context).textMuted,
      textStyle: Theme.of(context).textTheme.labelLarge!.copyWith(fontSize: 15),
    ),
    child: Text(label, textAlign: TextAlign.center),
  );
}
