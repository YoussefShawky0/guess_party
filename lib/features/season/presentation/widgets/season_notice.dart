import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/features/season/presentation/widgets/season_top_bar.dart';
import 'package:guess_party/features/season/presentation/season_palette.dart';

/// A season page without its pictures: the top bar and one message, with an
/// optional button. Used while loading, when the server has nothing to say
/// and for states that have nothing to draw.
class SeasonNotice extends StatelessWidget {
  const SeasonNotice({
    super.key,
    required this.title,
    this.message,
    this.action,
    this.onAction,
    this.loading = false,
  });

  final String title;
  final String? message;
  final String? action;
  final VoidCallback? onAction;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 18),
            SeasonTopBar(
              button: colors.surface,
              foreground: colors.textPrimary,
              title: title,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 56, 24, 24),
              child: Column(
                children: [
                  if (loading)
                    const CircularProgressIndicator(color: AppColors.primary)
                  else if (message != null)
                    Text(
                      message!,
                      key: const Key('season-notice'),
                      textAlign: TextAlign.center,
                      style: seasonText(
                        context,
                        size: 17,
                        weight: 600,
                        color: colors.textSecondary,
                      ),
                    ),
                  if (action != null)
                    TextButton(
                      key: const Key('season-notice-action'),
                      style: TextButton.styleFrom(
                        minimumSize: const Size(48, 48),
                      ),
                      onPressed: onAction,
                      child: Text(action!),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
