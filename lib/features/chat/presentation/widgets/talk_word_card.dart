import 'package:flutter/material.dart';
import 'package:guess_party/core/constants/app_colors.dart';
import 'package:guess_party/shared/design/soft_text.dart';

class TalkWordCard extends StatelessWidget {
  const TalkWordCard({
    super.key,
    required this.caption,
    required this.title,
    required this.color,
    required this.captionColor,
    required this.compact,
    required this.onTap,
  });

  final String caption;
  final String title;
  final Color color;
  final Color captionColor;
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: '$caption. $title',
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: color,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: compact ? 48 : 67),
          padding: EdgeInsets.symmetric(
            horizontal: 14,
            vertical: compact ? 3 : 7,
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!compact)
                Text(
                  caption,
                  textAlign: TextAlign.center,
                  style: softText(context, size: 13, color: captionColor),
                ),
              Text(
                title,
                textAlign: TextAlign.center,
                style: softText(
                  context,
                  size: compact ? 14 : 20,
                  weight: 800,
                  color: AppColors.textPrimary,
                ).copyWith(height: 1.3),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
