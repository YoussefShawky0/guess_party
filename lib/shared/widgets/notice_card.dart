import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/soft_text.dart';

/// The outlined card Game Over uses for news: a new badge, a finished
/// challenge, the cup result. [borderColor] carries the mood; the text still
/// says the same thing without it.
///
/// With [onTap] the whole card is the button; [tapKey] goes on that tap area.
class NoticeCard extends StatelessWidget {
  const NoticeCard({
    super.key,
    required this.borderColor,
    required this.child,
    this.onTap,
    this.tapKey,
  });

  final Color borderColor;
  final Widget child;
  final VoidCallback? onTap;
  final Key? tapKey;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final radius = BorderRadius.circular(16);
    return Material(
      color: colors.surface,
      borderRadius: radius,
      child: InkWell(
        key: tapKey,
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsetsDirectional.all(16),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(color: borderColor.withValues(alpha: 0.7)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// The heavy first line of a [NoticeCard].
class NoticeTitle extends StatelessWidget {
  const NoticeTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.titleLarge?.copyWith(
      color: AppColors.of(context).textPrimary,
      fontSize: 16,
    ),
  );
}

/// One line of a [NoticeCard]: a small [icon] and its [text].
class NoticeLine extends StatelessWidget {
  const NoticeLine({super.key, required this.icon, required this.text});

  final Widget icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ExcludeSemantics(child: icon),
      const SizedBox(width: 8),
      Flexible(
        child: Text(
          text,
          style: softText(
            context,
            size: 14,
            weight: 600,
            color: AppColors.of(context).textSecondary,
          ),
        ),
      ),
    ],
  );
}
