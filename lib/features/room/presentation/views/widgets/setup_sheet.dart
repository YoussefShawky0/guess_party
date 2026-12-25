import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/core/design/game_tokens.dart';
import 'package:guess_party/l10n/l10n.dart';
import 'package:guess_party/shared/design/game_button.dart';

/// Opens a bottom sheet of the Create Room form. It slides in only when the
/// player allows movement. The list scrolls when the text is very large.
Future<T?> showSetupSheet<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  final reduceMotion = MediaQuery.disableAnimationsOf(context);
  final radius = GameTokens.of(context).radius.lg;
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: AppColors.of(context).background,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
    ),
    sheetAnimationStyle: reduceMotion ? AnimationStyle.noAnimation : null,
    builder: (sheetContext) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: builder(sheetContext),
          ),
        ),
      ),
    ),
  );
}

/// A title, the [child] and an OK button that closes the sheet.
class SetupSheetBody extends StatelessWidget {
  const SetupSheetBody({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge!.copyWith(
              fontSize: 20,
              color: colors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 14),
        child,
        const SizedBox(height: 18),
        GameButton(
          key: const Key('setup-sheet-ok'),
          label: context.l10n.ok,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
